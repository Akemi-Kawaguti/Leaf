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
    /// The resident's name. `nil` means "do not change" when updating.
    var name: String?
    /// The post-it color asset name. `nil` means "do not change" when updating.
    var color: String?
    /// The avatar asset name. `nil` means "do not change" when updating.
    var avatar: String?

    /// Creates a draft. Pass `nil` for the fields that should stay as saved.
    init(name: String?, color: String?, avatar: String?) {
        self.name = name
        self.color = color
        self.avatar = avatar
    }

    /// The avatar as a ``Face``, or `nil` if the draft has no valid avatar.
    var face: Face? {
        avatar.flatMap { Face(rawValue: $0) }
    }
}

/// A person who lives in the household.
struct ResidentProfile: Identifiable, Equatable, Sendable {
    /// The record ID of the profile in the household zone.
    let id: CKRecord.ID
    /// The resident's name.
    let name: String
    /// The post-it color asset name. It matches the avatar (see ``Face/postItColor``).
    let color: String
    /// The avatar asset name, for example `"Avatar3"`.
    let avatar: String
    /// The record name of the resident's iCloud account. Match task creators with it, never by name.
    let accountRecordName: String
    /// The record ID of the household the resident belongs to.
    let householdID: CKRecord.ID

    /// Creates a resident profile.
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

    /// The avatar as a ``Face``. Falls back to ``Face/avatar1`` for an unknown value.
    var face: Face {
        Face(rawValue: avatar) ?? .avatar1
    }
}

/// One page of residents from a query.
struct ResidentPage: Equatable, Sendable {
    /// The residents of the page.
    let residents: [ResidentProfile]
    /// The cursor of the next page, or `nil` if this is the last one.
    let nextCursor: CKQueryOperation.Cursor?

    /// Creates a page.
    init(residents: [ResidentProfile], nextCursor: CKQueryOperation.Cursor?) {
        self.residents = residents
        self.nextCursor = nextCursor
    }
}
