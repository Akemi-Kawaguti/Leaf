//
//  CloudKitSupport.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Foundation
import CloudKit

/// Helpers shared by the household and resident repositories.
enum CloudKitSupport {

    /// Runs a CloudKit operation and translates its errors.
    ///
    /// Errors that are already ``HouseholdRepositoryError`` values are rethrown
    /// unchanged. `CKError` values are converted with ``mapError(_:recordID:)``.
    /// Other errors are rethrown as they are.
    ///
    /// - Parameters:
    ///   - recordID: The record the operation works on, used to build
    ///     ``HouseholdRepositoryError/recordNotFound(_:)`` and
    ///     ``HouseholdRepositoryError/saveConflict(_:)``. It is evaluated only
    ///     when an error occurs.
    ///   - operation: The work to perform.
    /// - Returns: The value returned by `operation`.
    static func performCloudKitOperation<T>(
        recordID: @autoclosure () -> CKRecord.ID? = nil,
        operation: () async throws -> T
    ) async throws -> T {
        do {
            return try await operation()
        } catch let error as HouseholdRepositoryError {
            throw error
        } catch let ckError as CKError {
            throw mapError(ckError, recordID: recordID())
        }
    }

    /// Checks that a record ID belongs to the zone of the household context.
    ///
    /// - Throws: ``HouseholdRepositoryError/zoneMismatch(expected:actual:)`` if the zones differ.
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

    /// Fetches a record, returning `nil` instead of failing when it does not exist.
    ///
    /// - Parameters:
    ///   - recordID: The record to fetch.
    ///   - database: The database that contains the record.
    /// - Returns: The record, or `nil` if CloudKit reports `CKError.Code.unknownItem`.
    /// - Throws: Any other CloudKit error.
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

    /// Converts a CloudKit error into a ``HouseholdRepositoryError``.
    ///
    /// - Parameters:
    ///   - ckError: The error reported by CloudKit.
    ///   - recordID: The record involved, if known. Without it, missing records
    ///     and save conflicts are reported as ``HouseholdRepositoryError/cloudKit(_:)``.
    /// - Returns: The matching repository error.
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
