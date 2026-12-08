//
//  ChoreDraft.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation

/// A day of the week on which a task repeats.
///
/// The raw values are stored in the `repeatDays` field of `Task` records.
enum WeekDay: String {
    case monday, tuesday, wednesday, thursday, friday, saturday, sunday
}

/// The editable fields of a task, before it is saved.
///
/// Pass a draft to ``TaskRepositoryProtocol/createTask(_:)`` to create a task,
/// or to ``TaskRepositoryProtocol/editTask(id:using:)`` to replace the fields
/// of an existing one.
struct ChoreDraft {
    /// The task title.
    let title: String
    /// The asset name of the task icon, for example `"Dish"`.
    let iconKey: String
    /// The date the task is scheduled for, or `nil` for an unscheduled task.
    let scheduledDate: Date?
    /// Whether the task is marked as a priority.
    let isPriority: Bool
    /// The weekdays on which the task repeats. Empty for a task that does not repeat.
    let repeatDays: Set<WeekDay>
}
