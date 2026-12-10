//
//  SheetEditTask.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import CloudKit
import SwiftUI

/// A sheet that edits or deletes an existing task.
///
/// It shows ``SheetAddTask`` in editing mode.
struct SheetEditTask: View {
    /// The repository that saves the task.
    let repository: any TaskRepositoryProtocol
    /// The task to edit.
    let task: CKRecord
    /// Called after the task is saved.
    let onSaved: () -> Void
    /// Deletes the task and returns whether it succeeded.
    let onDelete: () async throws -> Bool

    /// The edit sheet, which reuses ``SheetAddTask``.
    var body: some View {
        SheetAddTask(
            repository: repository,
            task: task,
            onDelete: onDelete,
            onSaved: onSaved
        )
    }
}
