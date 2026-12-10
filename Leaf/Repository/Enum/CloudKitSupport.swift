//
//  CloudKitSupport.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Foundation
import CloudKit

/// Helpers shared by the CloudKit repositories.
enum CloudKitSupport {

    /// Runs a CloudKit operation and turns CloudKit errors into ``HouseholdRepositoryError``.
    ///
    /// - Parameters:
    ///   - recordID: The record involved, used in `.recordNotFound` and `.saveConflict`.
    ///   - operation: The work to run.
    static func performCloudKitOperation<T>(
        recordID: @autoclosure () -> CKRecord.ID? = nil,
        operation: () async throws -> T
    ) async throws -> T {
        do {
            return try await operation()
        } catch let error as HouseholdRepositoryError {
            throw error
        } catch let ckError as CKError {
            #if DEBUG
            print("[Leaf/CloudKit] \(ckError.leafMessage)")
            print("[Leaf/CloudKit] Código \(ckError.code.rawValue): \(ckError.localizedDescription)")
            #endif

            throw mapError(ckError, recordID: recordID())
        }
    }

    /// Checks that a record belongs to the zone of the context.
    ///
    /// - Throws: ``HouseholdRepositoryError/zoneMismatch(expected:actual:)`` when it does not.
    static func validateZoneMatch(
        recordID: CKRecord.ID,
        context: HouseholdContext
    ) throws {
        guard recordID.zoneID == context.zoneID else {
            throw HouseholdRepositoryError.zoneMismatch(
                expected: context.zoneID,
                actual: recordID.zoneID
            )
        }
    }

    /// Fetches a record, or returns `nil` if it does not exist.
    static func fetchExistingRecord(
        withID recordID: CKRecord.ID,
        in database: CKDatabase
    ) async throws -> CKRecord? {
        do {
            return try await database.record(for: recordID)
        } catch let ckError as CKError where ckError.code == .unknownItem {
            return nil
        }
    }

    /// Maps a `CKError` to the ``HouseholdRepositoryError`` that the app shows.
    static func mapError(
        _ ckError: CKError,
        recordID: CKRecord.ID? = nil
    ) -> HouseholdRepositoryError {
        switch ckError.code {
        case .networkUnavailable, .networkFailure:
            return .networkUnavailable
        case .notAuthenticated:
            return .notAuthenticated
        case .permissionFailure:
            return .permissionFailure
        case .zoneNotFound, .userDeletedZone:
            return .zoneDeleted
        case .requestRateLimited, .serviceUnavailable, .zoneBusy:
            return .rateLimited(retryAfterSeconds: ckError.retryAfterSeconds)
        case .unknownItem:
            if let recordID {
                return .recordNotFound(recordID)
            }
            return .cloudKit(ckError.code)
        case .serverRecordChanged:
            if let recordID {
                return .saveConflict(recordID)
            }
            return .cloudKit(ckError.code)
        default:
            return .cloudKit(ckError.code)
        }
    }

}
