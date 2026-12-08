//
//  HouseholdRepositoryError.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// Errors reported by the household and resident repositories.
///
/// CloudKit failures are translated into these cases by
/// ``CloudKitSupport/mapError(_:recordID:)``, so the UI can react to them
/// without inspecting `CKError` codes.
enum HouseholdRepositoryError: Error, Equatable, Sendable {
    /// A name is required but the value is empty or contains only whitespace.
    case missingRequiredName
    /// The resident color or avatar is missing or blank.
    case missingRequiredProfileFields
    /// A record ID belongs to a different zone than the household context.
    ///
    /// - Parameters:
    ///   - expected: The zone of the household context.
    ///   - actual: The zone of the record ID that was supplied.
    case zoneMismatch(expected: CKRecordZone.ID, actual: CKRecordZone.ID)
    /// The operation requires the current account to own the household zone.
    ///
    /// - Parameter ownerName: The owner name of the zone that was supplied.
    case notZoneOwner(ownerName: String)
    /// The administrator resident ID does not belong to the current account.
    ///
    /// - Parameters:
    ///   - expected: The resident record ID of the current account.
    ///   - actual: The resident record ID that was supplied.
    case adminResidentMismatch(expected: CKRecord.ID, actual: CKRecord.ID)
    /// The current account is not the household administrator.
    case notHouseholdAdmin
    /// The administrator cannot be removed from their own household.
    case cannotRemoveAdministrator
    /// The stored time zone identifier does not name a known time zone.
    case invalidTimeZone(identifier: String)
    /// A record has a different type than the one the repository expected.
    case invalidRecordType(expected: String, actual: String)
    /// A required field of a record is missing, has the wrong type, or is blank.
    ///
    /// - Parameter field: The name of the invalid field.
    case corruptedRecord(field: String)
    /// The record does not exist in CloudKit.
    case recordNotFound(CKRecord.ID)
    /// The record changed on the server after it was fetched.
    case saveConflict(CKRecord.ID)
    /// The account is not allowed to perform the operation, usually because the share is read-only.
    case permissionFailure
    /// The household zone was not found or was deleted by the user.
    case zoneDeleted
    /// CloudKit is busy or limiting requests.
    ///
    /// - Parameter retryAfterSeconds: The delay suggested by CloudKit before retrying, if any.
    case rateLimited(retryAfterSeconds: TimeInterval?)
    /// The device has no network connection, or the request failed in transit.
    case networkUnavailable
    /// The user is not signed in to iCloud.
    case notAuthenticated
    /// Any other CloudKit failure, identified by its error code.
    case cloudKit(CKError.Code)
}
