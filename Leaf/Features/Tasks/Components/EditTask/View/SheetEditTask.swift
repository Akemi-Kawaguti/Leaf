//
//  SheetEditTask.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import CloudKit
import SwiftUI

struct SheetEditTask: View {
    let repository: any TaskRepositoryProtocol
    let task: CKRecord
    let onSaved: () -> Void
    let onDelete: () async -> Bool

    var body: some View {
        SheetAddTask(
            repository: repository,
            task: task,
            onDelete: onDelete,
            onSaved: onSaved
        )
    }
}
