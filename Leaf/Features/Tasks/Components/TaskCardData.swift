//
//  TaskCardData.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import Foundation

struct TaskCardData: Identifiable {

    let id = UUID()

    let title: String
    let date: String
    let icon: String

    let memberName: String
    let memberAvatar: String
    let memberColor: String

    let isPriority: Bool
    var isCompleted: Bool = false
}

