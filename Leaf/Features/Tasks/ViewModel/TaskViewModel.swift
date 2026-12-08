//
//  TaskViewModel.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import CloudKit
import Foundation
import Observation

@MainActor
@Observable
final class TaskViewModel {
    private(set) var selectedDay: Date
    private(set) var pendingTasks: [CKRecord] = []
    private(set) var completedTasks: [CKRecord] = []
    private(set) var failureCount = 0
    
    private(set) var isLoading = false
    private(set) var loadError: (any Error)?
    private(set) var mutationError: (any Error)?
    private(set) var busyTaskIDs: Set<CKRecord.ID> = []
    
    var selectedResident: ResidentProfile?
    
    private let repository: any TaskRepositoryProtocol
    private let currentAccountID: CKRecord.ID
    private let timeZone: TimeZone
    private var latestLoadID: UUID?
    
    init(
        repository: any TaskRepositoryProtocol,
        currentAccountID: CKRecord.ID,
        timeZone: TimeZone,
        selectedDay: Date = .now
    ) {
        self.repository = repository
        self.currentAccountID = currentAccountID
        self.timeZone = timeZone
        self.selectedDay = selectedDay
    }
    
    var visiblePendingTasks: [CKRecord] {
        HouseholdTaskIdentity.tasks(
            pendingTasks,
            for: selectedResident,
            currentAccountID: currentAccountID
        )
    }
    
    var visibleCompletedTasks: [CKRecord] {
        HouseholdTaskIdentity.tasks(
            completedTasks,
            for: selectedResident,
            currentAccountID: currentAccountID
        )
    }
    
    func canManage(_ task: CKRecord) -> Bool {
        HouseholdTaskIdentity.authorAccountName(
            of: task,
            currentAccountID: currentAccountID
        ) == currentAccountID.recordName
    }
    
    func selectDay(_ day: Date) async {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        if !calendar.isDate(day, inSameDayAs: selectedDay) {
            pendingTasks = []
            completedTasks = []
            failureCount = 0
        }
        
        selectedDay = day
        await reload()
    }
    
    func reload() async {
        let loadID = UUID()
        let day = selectedDay
        
        latestLoadID = loadID
        isLoading = true
        loadError = nil
        
        do {
            let pending = try await repository.listPendingTasks(
                for: day,
                timeZone: timeZone
            )
            
            guard latestLoadID == loadID else { return }
            try Task.checkCancellation()
            
            let completed = try await repository.listCompletedTasks(
                for: day,
                timeZone: timeZone
            )
            
            guard latestLoadID == loadID else { return }
            try Task.checkCancellation()
            
            pendingTasks = pending.tasks
            completedTasks = completed.tasks
            failureCount = pending.failureCount + completed.failureCount
        } catch {
            if latestLoadID == loadID && !Task.isCancelled {
                loadError = error
            }
            loadError = error
        }
        
        if latestLoadID == loadID {
            isLoading = false
        }
    }
    
    func complete(_ task: CKRecord) async -> Bool {
        guard canManage(task),
              busyTaskIDs.insert(task.recordID).inserted else {
            return false
        }
        
        let occurrenceDate = selectedDay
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
        
        await reload()
        busyTaskIDs.remove(task.recordID)
        return true
    }
    
    func delete(_ task: CKRecord) async -> Bool {
        guard canManage(task),
              busyTaskIDs.insert(task.recordID).inserted else {
            return false
        }
        
        mutationError = nil
        
        do {
            let deletedID = try await repository.deleteTask(id: task.recordID)
            
            pendingTasks.removeAll { $0.recordID == deletedID }
            completedTasks.removeAll { $0.recordID == deletedID }
        } catch {
            mutationError = error
            busyTaskIDs.remove(task.recordID)
            return false
        }
        
        await reload()
        busyTaskIDs.remove(task.recordID)
        return true
    }
}
