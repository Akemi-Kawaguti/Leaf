//
//  HouseholdWeeklyReport.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import Foundation
import CloudKit

/// How many tasks there were and how many were completed.
struct TaskProgress {
    /// The number of tasks.
    var total = 0
    /// The number of completed tasks.
    var completed = 0
}

/// The progress of one day.
struct DailyTaskProgress {
    /// The start of the day in the household time zone.
    let day: Date
    /// The tasks and completions of the day.
    let progress: TaskProgress
}

/// The progress of the household during one week.
struct HouseholdWeeklyReport {
    /// One entry for each day of the week.
    let days: [DailyTaskProgress]
    /// The progress of each task author, keyed by account record name.
    let byAccountName: [String: TaskProgress]
    /// How many records could not be read while building the report.
    let failureCount: Int
}

extension TaskRepositoryProtocol {
    /// Builds the weekly report for the ISO week that contains `selectedDay`.
    ///
    /// - Parameters:
    ///   - selectedDay: Any day of the week.
    ///   - timeZone: The household time zone.
    ///   - currentAccountID: The signed-in account.
    func weeklyReport(containing selectedDay: Date, timeZone: TimeZone, currentAccountID: CKRecord.ID) async throws -> HouseholdWeeklyReport {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone
        
        guard let week = calendar.dateInterval(of: .weekOfYear, for: selectedDay) else {
            throw CloudKitError.invalidDayInterval
        }
        
        var days: [DailyTaskProgress] = []
        var byAccountName: [String: TaskProgress] = [:]
        var countedUnscheduledTaskIDs = Set<CKRecord.ID>()
        var completedUnscheduledTaskIDs = Set<CKRecord.ID>()
        var failureCount = 0
        
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: week.start) else {
                throw CloudKitError.invalidDayInterval
            }
            
            let pending = try await listPendingTasks(for: day, timeZone: timeZone)
            let completed = try await listCompletedTasks(for: day, timeZone: timeZone)
            
            failureCount += pending.failureCount + completed.failureCount
            
            let completedIDs = Set(completed.tasks.map(\.recordID))
            var seen = Set<CKRecord.ID>()
            var daily = TaskProgress()
            
            for task in pending.tasks + completed.tasks {
                guard seen.insert(task.recordID).inserted else { continue }
                
                let isCompleted = completedIDs.contains(task.recordID)
                daily.total += 1
                
                if isCompleted {
                    daily.completed += 1
                }
                
                guard let accountName = HouseholdTaskIdentity.authorAccountName(of: task, currentAccountID: currentAccountID) else {
                    failureCount += 1
                    continue
                }
                
                let repeatDays = task["repeatDays"] as? [String] ?? []
                let isUnscheduled = task["scheduledDate"] == nil && repeatDays.isEmpty
                
                if isUnscheduled {
                    if countedUnscheduledTaskIDs.insert(task.recordID).inserted {
                        byAccountName[accountName, default: TaskProgress()].total += 1
                    }
                    
                    if isCompleted && completedUnscheduledTaskIDs.insert(task.recordID).inserted {
                        byAccountName[accountName, default: TaskProgress()].completed += 1
                    }
                } else {
                    byAccountName[accountName, default: TaskProgress()].total += 1

                    if isCompleted {
                        byAccountName[accountName, default: TaskProgress()].completed += 1
                    }
                }
            }
            
            days.append(DailyTaskProgress(day: day, progress: daily))
        }
        
        return HouseholdWeeklyReport(days: days, byAccountName: byAccountName, failureCount: failureCount)
    }
}
