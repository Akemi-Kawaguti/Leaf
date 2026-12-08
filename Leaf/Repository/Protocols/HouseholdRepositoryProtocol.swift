//
//  HouseholdRepositoryProtocol.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

enum HouseholdRepositoryError: Error, Equatable, Sendable {
    case missingRequiredName
    case missingRequiredProfileFields
    case zoneMismatch(expected: CKRecordZone.ID, actual: CKRecordZone.ID)
    case notZoneOwner(ownerName: String)
    case adminResidentMismatch(expected: CKRecord.ID, actual: CKRecord.ID)
    case invalidTimeZone(identifier: String)
    case invalidRecordType(expected: String, actual: String)
    case corruptedRecord(field: String)
    case recordNotFound(CKRecord.ID)
    case saveConflict(CKRecord.ID)
    case permissionFailure
    case zoneDeleted
    case rateLimited(retryAfterSeconds: TimeInterval?)
    case networkUnavailable
    case notAuthenticated
    case cloudKit(CKError.Code)
    case notImplemented
}

protocol HouseholdRepositoryProtocol: Sendable {

    func getOrCreateHousehold(
        name: String,
        timeZone: TimeZone,
        adminResidentID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> HouseholdInfo

}
