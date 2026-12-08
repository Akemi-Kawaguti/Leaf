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
    /// The resident's name, or `nil` if it was not entered yet.
    var name: String?
    /// The name of the resident's color asset, or `nil` if it was not chosen yet.
    var color: String?
    /// The key of the avatar illustration, or `nil` if it was not chosen yet.
    var avatar: String?

    /// Creates a draft with the given profile fields.
    init(name: String?, color: String?, avatar: String?) {
        self.name = name
        self.color = color
        self.avatar = avatar
    }

    /// The avatar illustration, or `nil` if the avatar is missing or unknown.
    var face: Face? {
        avatar.flatMap { Face(rawValue: $0) }
    }
}

/// A saved `Resident` record: a person who lives in the household.
///
/// See ``ResidentRepositoryProtocol`` for the difference between the record ID
/// and the account record name.
struct ResidentProfile: Identifiable, Equatable, Sendable {
    /// The record ID of the profile in the household zone.
    let id: CKRecord.ID
    /// The resident's display name.
    let name: String
    /// The name of the color asset that represents the resident, for example `"postItPink"`.
    let color: String
    /// The key of the avatar illustration, a ``Face`` raw value.
    let avatar: String
    /// The record name of the resident's iCloud account.
    ///
    /// Use it to match task creators and completion counts to this resident.
    let accountRecordName: String
    /// The record ID of the household the resident belongs to.
    let householdID: CKRecord.ID

    /// Creates a profile from its stored values.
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

    /// The avatar illustration, or ``Face/avatar1`` if the stored key is unknown.
    var face: Face {
        Face(rawValue: avatar) ?? .avatar1
    }
}

/// One page of residents returned by ``ResidentRepositoryProtocol/fetchResidents(householdID:cursor:limit:in:)``.
struct ResidentPage: Equatable, Sendable {
    /// The residents loaded successfully on this page.
    let residents: [ResidentProfile]
    /// The cursor for the next page, or `nil` if this is the last page.
    let nextCursor: CKQueryOperation.Cursor?

    /// Creates a page of residents.
    init(residents: [ResidentProfile], nextCursor: CKQueryOperation.Cursor?) {
        self.residents = residents
        self.nextCursor = nextCursor
    }
}
