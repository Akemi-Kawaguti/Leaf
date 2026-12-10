//
//  ChoreDraft.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation

/// A day of the week, used to repeat a task.
enum WeekDay: String {
    /// Monday.
    case monday
    /// Tuesday.
    case tuesday
    /// Wednesday.
    case wednesday
    /// Thursday.
    case thursday
    /// Friday.
    case friday
    /// Saturday.
    case saturday
    /// Sunday.
    case sunday
}

/// The values of a task before it is saved.
struct ChoreDraft {
    /// The task title.
    let title: String
    /// The asset name of the task icon.
    let iconKey: String
    /// The day the task happens, or `nil` for an unscheduled task.
    let scheduledDate: Date?
    /// The days of the week on which the task repeats. Empty for a task that does not repeat.
    let repeatDays: Set<WeekDay>
}
