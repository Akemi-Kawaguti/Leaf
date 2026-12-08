//
//  TaskCardData.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import Foundation
import CloudKit

struct TaskCardData: Identifiable {

    var id: CKRecord.ID = CKRecord.ID(recordName: UUID().uuidString)

    let title: String
    let date: String
    let icon: String

    let memberName: String
    let memberAvatar: String
    let memberColor: String

    let isPriority: Bool
    var isCompleted: Bool = false
}

