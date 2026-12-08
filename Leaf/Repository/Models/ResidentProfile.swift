//
//  ResidentProfile.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

struct ResidentDraft: Equatable, Sendable {
    let name: String?
    let color: String?
    let avatar: String?
    
    init(name: String?, color: String?, avatar: String?) {
        self.name = name
        self.color = color
        self.avatar = avatar
    }
}

struct ResidentProfile: Identifiable, Equatable, Sendable {
    let id: CKRecord.ID
    let name: String
    let color: String
    let avatar: String
    let accountRecordName: String
    let householdID: CKRecord.ID
    
    init(id: CKRecord.ID, name: String, color: String, avatar: String, accountRecordName: String, householdID: CKRecord.ID) {
        self.id = id
        self.name = name
        self.color = color
        self.avatar = avatar
        self.accountRecordName = accountRecordName
        self.householdID = householdID
    }
}

struct ResidentPage: Equatable, Sendable {
    let residents: [ResidentProfile]
    let nextCursor: CKQueryOperation.Cursor?

    init(residents: [ResidentProfile], nextCursor: CKQueryOperation.Cursor?) {
        self.residents = residents
        self.nextCursor = nextCursor
    }
}
