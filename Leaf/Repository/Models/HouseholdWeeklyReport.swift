//
//  HouseholdWeeklyReport.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import Foundation
import CloudKit

/// How many tasks exist and how many of them are completed.
struct TaskProgress {
    /// The number of tasks.
    var total = 0
    /// The number of completed tasks.
    var completed = 0
}

/// The task progress of the household on one day.
struct DailyTaskProgress {
    /// The start of the day in the household time zone.
    let day: Date
    /// The tasks of that day and how many were completed.
    let progress: TaskProgress
}

/// The task progress of a household during one week, per day and per resident.
///
/// Build it with ``TaskRepositoryProtocol/weeklyReport(containing:timeZone:currentAccountID:)``.
struct HouseholdWeeklyReport {
    /// The progress of each of the seven days, from Monday to Sunday.
    let days: [DailyTaskProgress]
    /// The progress of the week, keyed by the account record name of each task creator.
    ///
    /// Match the keys with ``ResidentProfile/accountRecordName``.
    let byAccountName: [String: TaskProgress]
    /// The number of records that failed to load while building the report.
    ///
    /// A value greater than zero means the report may be incomplete.
    let failureCount: Int
}

extension TaskRepositoryProtocol {
    /// Builds the task report for the week that contains a day.
    ///
    /// The week follows the ISO 8601 calendar, so it starts on Monday. For each
    /// day, the method combines the pending and completed tasks of that day.
    ///
    /// Each scheduled or repeating task counts once per day it occurs. An
    /// unscheduled task counts once for the whole week in ``HouseholdWeeklyReport/byAccountName``,
    /// even though it appears on several days.
    ///
    /// - Parameters:
    ///   - selectedDay: Any date within the week to report.
    ///   - timeZone: The household time zone, which defines the days and the week.
    ///   - currentAccountID: The current iCloud account, used to identify task creators.
    /// - Returns: The progress per day and per task creator.
    /// - Throws: ``CloudKitError/invalidDayInterval`` if the week cannot be computed,
    ///   or any error thrown by ``TaskRepositoryProtocol/listPendingTasks(for:timeZone:)``
    ///   and ``TaskRepositoryProtocol/listCompletedTasks(for:timeZone:)``.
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
