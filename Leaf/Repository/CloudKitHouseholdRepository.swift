//
//  CloudKitHouseholdRepository.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

struct CloudKitHouseholdRepository: HouseholdRepositoryProtocol {

    private let residentRepository: any ResidentRepositoryProtocol

    init(residentRepository: any ResidentRepositoryProtocol) {
        self.residentRepository = residentRepository
    }

    init(container: CKContainer = .default()) {
        self.residentRepository = CloudKitResidentRepository(container: container)
    }

    /// Whether `resident` is the Leaf administrator of `household`.
    ///
    /// This reads the `adminResident` field only. It says nothing about the
    /// permissions the person has in the CKShare.
    func isAdmin(
        resident: ResidentProfile,
        for household: HouseholdInfo
    ) -> Bool {
        resident.id == household.adminResidentID
    }

    func fetchHousehold(
        in context: HouseholdContext
    ) async throws -> HouseholdInfo? {
        let householdRecordID = Self.householdRecordID(in: context.zoneID)

        return try await CloudKitSupport.performCloudKitOperation(recordID: householdRecordID) {
            guard let record = try await CloudKitSupport.fetchExistingRecord(
                withID: householdRecordID,
                in: context.database
            ) else {
                return nil
            }

            return try Self.makeHouseholdInfo(from: record)
        }
    }

    func getOrCreateHousehold(
        name: String,
        timeZone: TimeZone,
        adminResidentID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> HouseholdInfo {
        try CloudKitSupport.validateZoneMatch(
            recordID: adminResidentID,
            context: context
        )
        try Self.validateZoneOwnership(context: context)

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw HouseholdRepositoryError.missingRequiredName
        }

        let householdRecordID = Self.householdRecordID(in: context.zoneID)

        return try await CloudKitSupport.performCloudKitOperation(recordID: householdRecordID) {
            let expectedAdminID = try await residentRepository.currentResidentRecordID(in: context)
            guard adminResidentID == expectedAdminID else {
                throw HouseholdRepositoryError.adminResidentMismatch(
                    expected: expectedAdminID,
                    actual: adminResidentID
                )
            }

            if let existingRecord = try await CloudKitSupport.fetchExistingRecord(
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
