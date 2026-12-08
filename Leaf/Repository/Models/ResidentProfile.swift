//
//  ResidentProfile.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// The editable profile fields, before anything is saved.
///
/// A draft can be incomplete. `avatar` is the stable key of an illustration in
/// the app catalog (`Face.rawValue`, for example `"Avatar3"`), never image data.
/// `Codable` so an unfinished profile can be kept on the device until the
/// household is known.
struct ResidentDraft: Codable, Equatable, Sendable {
    var name: String?
    var color: String?
    var avatar: String?

    init(name: String?, color: String?, avatar: String?) {
        self.name = name
        self.color = color
        self.avatar = avatar
    }

    var face: Face? {
        avatar.flatMap { Face(rawValue: $0) }
    }
}

struct ResidentProfile: Identifiable, Equatable, Sendable {
    let id: CKRecord.ID
    let name: String
    let color: String
    let avatar: String
    let accountRecordName: String
    let householdID: CKRecord.ID

    init(
        id: CKRecord.ID,
        name: String,
        color: String,
        avatar: String,
        accountRecordName: String,
        householdID: CKRecord.ID
    ) {
        self.id = id
        self.name = name
        self.color = color
        self.avatar = avatar
        self.accountRecordName = accountRecordName
        self.householdID = householdID
    }

    var face: Face {
        Face(rawValue: avatar) ?? .avatar1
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
