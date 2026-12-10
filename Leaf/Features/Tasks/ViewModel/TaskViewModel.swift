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

            if pendingOnly {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = timeZone
                let key = calendar.startOfDay(for: day)

                recentDays.removeAll { $0.day == key }

                if result.failureCount == 0 {
                    recentDays.append((key, result.pending))

                    if recentDays.count > 7 {
                        recentDays.removeFirst()
                    }
                }
            }

            pendingTasks = result.pending
            completedTasks = result.completed
            failureCount = result.failureCount
        } catch {
            guard latestLoadID == loadID, !Task.isCancelled else { return }

            invalidateDayCache()

            if let cloud = error as? CKError,
               [.permissionFailure, .notAuthenticated, .zoneNotFound, .userDeletedZone]
                .contains(cloud.code) {
                pendingTasks = []
                completedTasks = []
            }

            loadError = error
        }
    }
    
    /// Marks a task as completed on the selected day, then reloads the tasks.
    ///
    /// - Returns: `true` if the task was completed, `false` if the user cannot
    ///   manage it, if it is already busy, or if the request failed. In that case,
    ///   ``mutationError`` describes the failure.
    func complete(_ task: CKRecord) async -> Bool {
        guard canManage(task),
              busyTaskIDs.insert(task.recordID).inserted else {
            return false
        }
        
        let occurrenceDate = showsAllTasks ? Date.now : selectedDay
        mutationError = nil
        
        do {
            _ = try await repository.completeTask(
                id: task.recordID,
                occurrenceDate: occurrenceDate,
                timeZone: timeZone
            )
        } catch {
            mutationError = error
            busyTaskIDs.remove(task.recordID)
            return false
        }
        
        invalidateDayCache()
        
        await reload()
        busyTaskIDs.remove(task.recordID)
        return true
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
