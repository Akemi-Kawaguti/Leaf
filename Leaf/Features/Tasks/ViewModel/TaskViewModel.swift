//
//  TaskViewModel.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import CloudKit
import Foundation
import Observation

/// Loads the pending and completed tasks of a day, and completes or deletes tasks.
///
/// Only the creator of a task can complete or delete it. See ``canManage(_:)``.
@MainActor
@Observable
final class TaskViewModel {
    /// The day whose tasks are loaded.
    private(set) var selectedDay: Date
    /// The tasks still pending on the selected day.
    private(set) var pendingTasks: [CKRecord] = []
    /// The tasks completed on the selected day.
    private(set) var completedTasks: [CKRecord] = []
    /// The number of records that failed to load. When greater than zero, the lists may be incomplete.
    private(set) var failureCount = 0
    
    /// Whether a load is in progress.
    private(set) var isLoading = false
    /// The error of the last load, if it failed.
    private(set) var loadError: (any Error)?
    /// The error of the last completion or deletion, if it failed.
    private(set) var mutationError: (any Error)?
    /// The tasks with a completion or deletion in progress.
    private(set) var busyTaskIDs: Set<CKRecord.ID> = []
    
    /// The resident used to filter the visible tasks, or `nil` to show every task.
    var selectedResident: ResidentProfile?
    
    private let repository: any TaskRepositoryProtocol
    private let currentAccountID: CKRecord.ID
    private let timeZone: TimeZone
    private let showsAllTasks: Bool
    private var latestLoadID: UUID?
    private let pendingOnly: Bool
    private var recentDays: [(day: Date, tasks: [CKRecord])] = []
    private var recentCreations: [(record: CKRecord, savedAt: Date)] = []
    
    private struct RecentCompletion {
        let task: CKRecord
        let occurrenceDate: Date
        let confirmedAt: Date
    }

    private var recentCompletions: [RecentCompletion] = []

    private func isSameHouseholdDay(_ first: Date, _ second: Date) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.isDate(first, inSameDayAs: second)
    }

    private func applies(_ completion: RecentCompletion, to day: Date) -> Bool {
        let task = completion.task
        let repeatDays = task["repeatDays"] as? [String] ?? []

        if showsAllTasks && repeatDays.isEmpty {
            return true
        }

        if pendingOnly && repeatDays.isEmpty && task["scheduledDate"] == nil {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            return calendar.startOfDay(for: day)
                >= calendar.startOfDay(for: completion.occurrenceDate)
        }

        return isSameHouseholdDay(completion.occurrenceDate, day)
    }

    func didCreateTask(_ record: CKRecord) {
        guard showsAllTasks else { return }

        invalidateDayCache()

        let id = record.recordID
        recentCreations.removeAll { $0.record.recordID == id }
        recentCreations.insert((record: record, savedAt: .now), at: 0)

        pendingTasks.removeAll { $0.recordID == id }
        pendingTasks.insert(record, at: 0)
    }
    
    private func pendingAfterReload(
        _ pending: [CKRecord],
        completed: [CKRecord]
    ) -> [CKRecord] {
        guard showsAllTasks, !recentCreations.isEmpty else {
            return pending
        }

        let returnedIDs = Set(pending.map(\.recordID))
            .union(completed.map(\.recordID))

        let cutoff = Date.now.addingTimeInterval(-60)

        recentCreations.removeAll { creation in
            returnedIDs.contains(creation.record.recordID)
                || creation.savedAt < cutoff
        }

        return recentCreations.map(\.record) + pending
    }

    /// Forgets the tasks kept for the recent days, so the next load reads them again.
    func invalidateDayCache() {
        recentDays.removeAll()
    }
    
    /// Creates a view model for a household.
    ///
    /// - Parameters:
    ///   - repository: The repository that reads and changes tasks.
    ///   - currentAccountID: The current iCloud account.
    ///   - timeZone: The household time zone.
    ///   - selectedDay: The day to load first.
    init(
        repository: any TaskRepositoryProtocol,
        currentAccountID: CKRecord.ID,
        timeZone: TimeZone,
        selectedDay: Date = .now,
        showsAllTasks: Bool = false,
        pendingOnly: Bool = false
    ) {
        self.repository = repository
        self.currentAccountID = currentAccountID
        self.timeZone = timeZone
        self.selectedDay = selectedDay
        self.showsAllTasks = showsAllTasks
        self.pendingOnly = pendingOnly
    }
    
    /// The pending tasks, filtered by ``selectedResident``.
    var visiblePendingTasks: [CKRecord] {
        HouseholdTaskIdentity.tasks(
            pendingTasks,
            for: selectedResident,
            currentAccountID: currentAccountID
        )
    }
    
    /// The completed tasks, filtered by ``selectedResident``.
    var visibleCompletedTasks: [CKRecord] {
        HouseholdTaskIdentity.tasks(
            completedTasks,
            for: selectedResident,
            currentAccountID: currentAccountID
        )
    }
    
    /// Whether the current user created the task, and so can edit, complete or delete it.
    func canManage(_ task: CKRecord) -> Bool {
        HouseholdTaskIdentity.authorAccountName(
            of: task,
            currentAccountID: currentAccountID
        ) == currentAccountID.recordName
    }
    
    /// Selects a day and loads its tasks.
    ///
    /// The lists are cleared first when the day changes, so tasks of the previous
    /// day are never shown as tasks of the new day.
    func selectDay(_ day: Date) async {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        if !calendar.isDate(day, inSameDayAs: selectedDay) {
            let key = calendar.startOfDay(for: day)
            pendingTasks = recentDays.first { $0.day == key }?.tasks ?? []
            completedTasks = []
            failureCount = 0
        }

        selectedDay = day
        await reload()
    }
    
    /// Loads the pending and completed tasks of the selected day.
    ///
    /// When loads overlap, only the latest one updates the state.
    func reload() async {
        let loadID = UUID()
        let day = showsAllTasks ? Date.now : selectedDay

        latestLoadID = loadID
        isLoading = true
        loadError = nil

        defer {
            if latestLoadID == loadID {
                isLoading = false
            }
        }

        do {
            let result: (
                pending: [CKRecord],
                completed: [CKRecord],
                failureCount: Int
            )

            if showsAllTasks {
                result = try await repository.listTaskOverview(
                    on: day,
                    timeZone: timeZone
                )
            } else {
                let pending = try await repository.listPendingTasks(
                    for: day,
                    timeZone: timeZone
                )

                guard latestLoadID == loadID else { return }
                try Task.checkCancellation()

                let completed: (tasks: [CKRecord], failureCount: Int)

                if pendingOnly {
                    completed = ([], 0)
                } else {
                    completed = try await repository.listCompletedTasks(
                        for: day,
                        timeZone: timeZone
                    )
                }

                result = (
                    pending: pending.tasks,
                    completed: completed.tasks,
                    failureCount: pending.failureCount + completed.failureCount
                )
            }

            guard latestLoadID == loadID else { return }
            try Task.checkCancellation()
            
            let cutoff = Date.now.addingTimeInterval(-60)
            let serverCompletedIDs = Set(result.completed.map(\.recordID))

            recentCompletions.removeAll { completion in
                completion.confirmedAt < cutoff
                    || (applies(completion, to: day)
                        && serverCompletedIDs.contains(completion.task.recordID))
            }

            let localCompletions = recentCompletions.filter { applies($0, to: day) }
            let localCompletedIDs = Set(localCompletions.map { $0.task.recordID })

            let mergedPending = pendingAfterReload(
                result.pending,
                completed: result.completed
            ).filter { !localCompletedIDs.contains($0.recordID) }

            let mergedCompleted: [CKRecord] = pendingOnly
                ? []
                : localCompletions.map(\.task) + result.completed

            if pendingOnly {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = timeZone
                let key = calendar.startOfDay(for: day)

                recentDays.removeAll { $0.day == key }

                if result.failureCount == 0 {
                    recentDays.append((key, mergedPending))

                    if recentDays.count > 7 {
                        recentDays.removeFirst()
                    }
                }
            }

            pendingTasks = mergedPending
            completedTasks = mergedCompleted
            failureCount = result.failureCount
        } catch {
            guard latestLoadID == loadID, !Task.isCancelled else { return }

            invalidateDayCache()

            if let cloud = error as? CKError,
               [.permissionFailure, .notAuthenticated, .zoneNotFound, .userDeletedZone]
                .contains(cloud.code) {
                pendingTasks = []
                completedTasks = []
                recentCreations.removeAll()
                recentCompletions.removeAll()
            }

            loadError = error
        }
    }
    
    /// Marks a task as completed on the selected day, then reloads the tasks.
    ///
    /// - Returns: `true` if the task was completed, `false` if the user cannot
    ///   manage it, if it is already busy, or if the request failed. In that case,
    ///   ``mutationError`` describes the failure.
    func complete(_ task: CKRecord,onConfirmed: () -> Void = {}) async -> Bool {
        let id = task.recordID

        guard canManage(task), busyTaskIDs.insert(id).inserted else {
            return false
        }

        defer { busyTaskIDs.remove(id) }

        let requestedDate = showsAllTasks ? Date.now : selectedDay
        mutationError = nil

        do {
            let saved = try await repository.completeTask(
                id: id,
                occurrenceDate: requestedDate,
                timeZone: timeZone
            )

            // Se a ocorrência já existia, o repositório devolve o registro
            // existente. Nesse caso, vale a data que está no CloudKit.
            let occurrenceDate = saved["occurrenceDate"] as? Date ?? requestedDate
            let confirmation = RecentCompletion(
                task: task,
                occurrenceDate: occurrenceDate,
                confirmedAt: .now
            )

            recentCreations.removeAll { $0.record.recordID == id }
            recentCompletions.removeAll {
                $0.task.recordID == id
                    && isSameHouseholdDay($0.occurrenceDate, occurrenceDate)
            }
            recentCompletions.insert(confirmation, at: 0)
            invalidateDayCache()

            let visibleDay = showsAllTasks ? Date.now : selectedDay

            if applies(confirmation, to: visibleDay) {
                pendingTasks.removeAll { $0.recordID == id }

                if !pendingOnly {
                    completedTasks.removeAll { $0.recordID == id }
                    completedTasks.insert(task, at: 0)
                }
            }

            onConfirmed()
            await reload()
            return true
        } catch {
            mutationError = error
            return false
        }
    }
    
    /// Deletes a task, then reloads the tasks.
    ///
    /// - Returns: `true` if the task was deleted, `false` if the user cannot
    ///   manage it, if it is already busy, or if the request failed. In that case,
    ///   ``mutationError`` describes the failure.
    func delete(_ task: CKRecord) async -> Bool {
        do {
            return try await deleteIfAllowed(task)
        } catch {
            return false
        }
    }

    /// Deletes a task if the current user may manage it.
    ///
    /// - Returns: `true` if the task was deleted, `false` if the user cannot manage it or it is already being changed.
    func deleteIfAllowed(_ task: CKRecord) async throws -> Bool {
        guard canManage(task),
              busyTaskIDs.insert(task.recordID).inserted else {
            return false
        }

        defer {
            busyTaskIDs.remove(task.recordID)
        }

        mutationError = nil

        do {
            let deletedID = try await repository.deleteTask(id: task.recordID)
            recentCreations.removeAll { $0.record.recordID == deletedID }
            
            recentCompletions.removeAll { $0.task.recordID == deletedID }

            pendingTasks.removeAll { $0.recordID == deletedID }
            completedTasks.removeAll { $0.recordID == deletedID }
        } catch {
            mutationError = error
            throw error
        }
        
        invalidateDayCache()

        await reload()
        return true
    }
}
