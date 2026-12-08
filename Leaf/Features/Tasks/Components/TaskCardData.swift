//
//  TaskCardData.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import Foundation
import CloudKit

/// The values displayed by the task cards and the task detail sheet.
struct TaskCardData: Identifiable {

    /// The record ID of the task.
    var id: CKRecord.ID = CKRecord.ID(recordName: UUID().uuidString)

    /// The task title.
    let title: String
    /// The formatted date of the day being displayed.
    let date: String
    /// The asset name of the task icon.
    let icon: String

    /// The name of the resident who created the task.
    let memberName: String
    /// The avatar asset of the resident who created the task.
    let memberAvatar: String
    /// The color asset of the resident who created the task.
    let memberColor: String

    /// Whether the task is a priority.
    let isPriority: Bool
    /// Whether the task is completed on the displayed day.
    var isCompleted: Bool = false
}

