//
//  ChoreDraft.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation

enum WeekDay: String {
    case monday, tuesday, wednesday, thursday, friday, saturday, sunday
}

struct ChoreDraft {
    let title: String
    let iconKey: String
    let scheduledDate: Date?
    let isPriority: Bool
    let repeatDays: Set<WeekDay>
}
