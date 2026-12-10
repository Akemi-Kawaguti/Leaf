//
//  TaskReminderPlanner.swift
//  Leaf
//

import CloudKit
import Foundation

/// A local notification that reminds the user of a task occurrence.
struct TaskReminder: Equatable {
    /// The notification identifier. It is stable for each task occurrence.
    let id: String
    /// The task title.
    let title: String
    /// When the reminder fires.
    let fireDate: Date
}

/// Decides which task reminders to schedule. It has no side effects, so it can be tested.
///
/// - A task with a scheduled date is reminded at that date and time.
/// - A repeating task is reminded on each repeat day, at the time of its
///   scheduled date, or at ``defaultHour`` when it has no date.
/// - A task with neither a date nor repeat days has no reminder.
/// - Occurrences already completed, or already in the past, are skipped.
struct TaskReminderPlanner {
    /// The prefix of every reminder identifier, used to replace them all at once.
    static let identifierPrefix = "task-reminder-"

    /// How many days ahead to schedule repeating tasks.
    var horizonDays = 14
    /// The maximum number of reminders. iOS keeps at most 64 pending notifications.
    var limit = 50
    /// The hour used for repeating tasks without a scheduled time.
    var defaultHour = 9

    /// Plans the reminders for the given tasks.
    ///
    /// - Parameters:
    ///   - tasks: The tasks to remind. Pass only the tasks of the current user.
    ///   - completedRecordNames: The record names of the `Completion` records
    ///     of today and later, which mark occurrences as done.
    ///   - now: The current date.
    ///   - timeZone: The household time zone.
    /// - Returns: The reminders, soonest first, limited to ``limit``.
    func reminders(
        for tasks: [CKRecord],
        completedRecordNames: Set<String>,
        now: Date,
        timeZone: TimeZone
    ) -> [TaskReminder] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        var result: [TaskReminder] = []

        for task in tasks {
            let title = (task["title"] as? String) ?? "Tarefa"
            let scheduledDate = task["scheduledDate"] as? Date
            let repeatDays = Set((task["repeatDays"] as? [String] ?? []).compactMap(WeekDay.init(rawValue:)))

            if repeatDays.isEmpty {
                guard let scheduledDate, scheduledDate > now else { continue }
                append(task, title: title, fireDate: scheduledDate, calendar: calendar,
                       completed: completedRecordNames, to: &result)
                continue
            }

            let hour = scheduledDate.map { calendar.component(.hour, from: $0) } ?? defaultHour
            let minute = scheduledDate.map { calendar.component(.minute, from: $0) } ?? 0
            let firstDay = calendar.startOfDay(for: max(now, scheduledDate ?? now))

            for offset in 0..<horizonDays {
                guard let day = calendar.date(byAdding: .day, value: offset, to: firstDay),
                      repeatDays.contains(Self.weekday(of: day, calendar: calendar)),
                      let fireDate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day),
                      fireDate > now
                else { continue }

                append(task, title: title, fireDate: fireDate, calendar: calendar,
                       completed: completedRecordNames, to: &result)
            }
        }

        return Array(result.sorted { $0.fireDate < $1.fireDate }.prefix(limit))
    }

    /// The record name of the `Completion` of a task occurrence.
    ///
    /// Matches the identifier built by ``CloudKitTaskRepository`` for scheduled and repeating tasks.
    static func completionRecordName(taskRecordName: String, day: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        return "completion-\(taskRecordName)-\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    /// The reminder identifier of a task occurrence.
    static func identifier(taskRecordName: String, day: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        return "\(identifierPrefix)\(taskRecordName)-\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    private func append(
        _ task: CKRecord,
        title: String,
        fireDate: Date,
        calendar: Calendar,
        completed: Set<String>,
        to result: inout [TaskReminder]
    ) {
        let name = task.recordID.recordName
        guard !completed.contains(Self.completionRecordName(taskRecordName: name, day: fireDate, calendar: calendar)) else {
            return
        }
        result.append(TaskReminder(
            id: Self.identifier(taskRecordName: name, day: fireDate, calendar: calendar),
            title: title,
            fireDate: fireDate
        ))
    }

    private static func weekday(of day: Date, calendar: Calendar) -> WeekDay {
        switch calendar.component(.weekday, from: day) {
        case 1: return .sunday
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        default: return .saturday
        }
    }
}
