//
//  CloudKitHouseholdRepository.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit
import os

struct CloudKitHouseholdRepository: HouseholdRepositoryProtocol {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Leaf",
        category: "CloudKitHouseholdRepository"
    )

    private let container: CKContainer
    private let residentRepository: any ResidentRepositoryProtocol

    init(
        container: CKContainer = .default(),
        residentRepository: any ResidentRepositoryProtocol
    ) {
        self.container = container
        self.residentRepository = residentRepository
    }

    init(container: CKContainer = .default()) {
        self.container = container
        self.residentRepository = CloudKitResidentRepository(container: container)
    }

    func getOrCreateHousehold(
        name: String,
        timeZone: TimeZone,
        adminResidentID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> HouseholdInfo {
        try Self.validateZoneMatch(
            recordID: adminResidentID,
            context: context
        )
        try Self.validateZoneOwnership(context: context)

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw HouseholdRepositoryError.missingRequiredName
        }

        let householdRecordID = Self.householdRecordID(in: context.zoneID)

        return try await performCloudKitOperation(recordID: householdRecordID) {
            let expectedAdminID = try await residentRepository.currentResidentRecordID(in: context)
            guard adminResidentID == expectedAdminID else {
                throw HouseholdRepositoryError.adminResidentMismatch(
                    expected: expectedAdminID,
                    actual: adminResidentID
                )
            }

            if let existingRecord = try await fetchExistingRecord(
                withID: householdRecordID,
                in: context.database
            ) {
                return try Self.makeHouseholdInfo(from: existingRecord)
            }

            let newRecord = CKRecord(
                recordType: "Household",
                recordID: householdRecordID
            )
            newRecord["name"] = trimmedName as CKRecordValue
            newRecord["createdAt"] = Date() as CKRecordValue
            newRecord["timeZoneIdentifier"] = timeZone.identifier as CKRecordValue
            newRecord["adminResident"] = CKRecord.Reference(
                recordID: adminResidentID,
                action: .none
            )

            do {
                let savedRecord = try await context.database.save(newRecord)
                return try Self.makeHouseholdInfo(from: savedRecord)
            } catch let ckError as CKError where ckError.code == .serverRecordChanged {
                let winnerRecord = try await context.database.record(for: householdRecordID)
                return try Self.makeHouseholdInfo(from: winnerRecord)
            }
        }
    }

    // MARK: - Private Helpers

    private func performCloudKitOperation<T>(
        recordID: @autoclosure () -> CKRecord.ID? = nil,
        operation: () async throws -> T
    ) async throws -> T {
        do {
            return try await operation()
        } catch let error as HouseholdRepositoryError {
            throw error
        } catch let ckError as CKError {
            throw Self.mapError(ckError, recordID: recordID())
        }
    }

    private static func validateZoneMatch(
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

    private static func validateZoneOwnership(
        context: HouseholdContext
    ) throws {
        guard context.zoneID.ownerName == CKCurrentUserDefaultName else {
            throw HouseholdRepositoryError.notZoneOwner(
                ownerName: context.zoneID.ownerName
            )
        }
    }

    private static func householdRecordID(
        in zoneID: CKRecordZone.ID
    ) -> CKRecord.ID {
        CKRecord.ID(
            recordName: "household",
            zoneID: zoneID
        )
    }

    private func fetchExistingRecord(
        withID recordID: CKRecord.ID,
        in database: CKDatabase
    ) async throws -> CKRecord? {
        do {
            return try await database.record(for: recordID)
        } catch let ckError as CKError where ckError.code == .unknownItem {
            return nil
        }
    }

    private static func mapError(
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

    private static func makeHouseholdInfo(from record: CKRecord) throws -> HouseholdInfo {
        guard record.recordType == "Household" else {
            throw HouseholdRepositoryError.invalidRecordType(
                expected: "Household",
                actual: record.recordType
            )
        }

        guard let name = record["name"] as? String,
              !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw HouseholdRepositoryError.corruptedRecord(field: "name")
        }

        guard let createdAt = record["createdAt"] as? Date else {
            throw HouseholdRepositoryError.corruptedRecord(field: "createdAt")
        }

        guard let timeZoneIdentifier = record["timeZoneIdentifier"] as? String,
              !timeZoneIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw HouseholdRepositoryError.corruptedRecord(field: "timeZoneIdentifier")
        }

        guard TimeZone(identifier: timeZoneIdentifier) != nil else {
            throw HouseholdRepositoryError.invalidTimeZone(identifier: timeZoneIdentifier)
        }

        guard let adminRef = record["adminResident"] as? CKRecord.Reference else {
            throw HouseholdRepositoryError.corruptedRecord(field: "adminResident")
        }

        return HouseholdInfo(
            id: record.recordID,
            name: name,
            createdAt: createdAt,
            adminResidentID: adminRef.recordID,
            timeZoneIdentifier: timeZoneIdentifier
        )
    }
}
