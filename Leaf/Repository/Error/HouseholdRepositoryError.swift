//
//  HouseholdRepositoryError.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// Errors of the household and resident repositories.
enum HouseholdRepositoryError: Error, Equatable, Sendable {
    /// The name is empty.
    case missingRequiredName
    /// The color or the avatar is missing.
    case missingRequiredProfileFields
    /// A record is not in the zone of the context.
    case zoneMismatch(expected: CKRecordZone.ID, actual: CKRecordZone.ID)
    /// Only the owner of the household zone can do this.
    case notZoneOwner(ownerName: String)
    /// The household names a different administrator than the current resident.
    case adminResidentMismatch(expected: CKRecord.ID, actual: CKRecord.ID)
    /// The current account is not the household administrator.
    case notHouseholdAdmin
    /// The administrator cannot be removed from their own household.
    case cannotRemoveAdministrator
    /// The time zone identifier is unknown.
    case invalidTimeZone(identifier: String)
    /// A record has a different type than expected.
    case invalidRecordType(expected: String, actual: String)
    /// A record is missing a field or has an invalid value.
    case corruptedRecord(field: String)
    /// The record does not exist.
    case recordNotFound(CKRecord.ID)
    /// The record changed on the server while it was edited.
    case saveConflict(CKRecord.ID)
    /// The account is not allowed to do this. A participant may only have read access.
    case permissionFailure
    /// The household zone was deleted.
    case zoneDeleted
    /// CloudKit asked the app to wait before trying again.
    case rateLimited(retryAfterSeconds: TimeInterval?)
    /// There is no internet connection.
    case networkUnavailable
    /// The user is not signed in to iCloud.
    case notAuthenticated
    /// Any other CloudKit error.
    case cloudKit(CKError.Code)
}
