//
//  CloudKitHouseholdRepository.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// Reads, creates and manages the `Household` record in CloudKit.
///
/// Conflicting creations converge on a single record, because the record name
/// is always `"household"`. When a save fails with a server conflict, the
/// repository returns the record that was saved first.
struct CloudKitHouseholdRepository: HouseholdRepositoryProtocol {
    func deleteHousehold(_ household: HouseholdInfo, in context: HouseholdContext) async throws {
        
    }
    

    private let residentRepository: any ResidentRepositoryProtocol

    /// Creates a repository that uses the given resident repository to identify
    /// the current account's resident.
    init(residentRepository: any ResidentRepositoryProtocol) {
        self.residentRepository = residentRepository
    }

    /// Creates a repository that uses a ``CloudKitResidentRepository`` for the given container.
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
    
    func removeResident(
        _ resident: ResidentProfile,
        from household: HouseholdInfo,
        in context: HouseholdContext
    ) async throws {
        try CloudKitSupport.validateZoneMatch(recordID: resident.id, context: context)
        try CloudKitSupport.validateZoneMatch(recordID: household.id, context: context)
        try Self.validateZoneOwnership(context: context)

        guard resident.id != household.adminResidentID else {
            throw HouseholdRepositoryError.cannotRemoveAdministrator
        }

        try await CloudKitSupport.performCloudKitOperation(recordID: resident.id) {
            let currentResidentID = try await residentRepository.currentResidentRecordID(in: context)
            guard currentResidentID == household.adminResidentID else {
                throw HouseholdRepositoryError.notHouseholdAdmin
            }

            var recordsToSave: [CKRecord] = []

            if let share = try await Self.fetchShare(in: context),
               let participant = share.participants.first(where: {
                   $0.userIdentity.userRecordID?.recordName == resident.accountRecordName
               }) {
                share.removeParticipant(participant)
                recordsToSave.append(share)
            }

            let result = try await context.database.modifyRecords(
                saving: recordsToSave,
                deleting: [resident.id]
            )

            for (_, saveResult) in result.saveResults {
                _ = try saveResult.get()
            }

            for (_, deleteResult) in result.deleteResults {
                do {
                    try deleteResult.get()
                } catch let ckError as CKError where ckError.code == .unknownItem {
                    // Already deleted: removing twice is not an error.
                }
            }
        }
    }

    // MARK: - Private Helpers
    
    /// Returns the `CKShare` of the household zone, or `nil` if the zone is not shared.
    private static func fetchShare(in context: HouseholdContext) async throws -> CKShare? {
        let zone = try await context.database.recordZone(for: context.zoneID)

        guard let reference = zone.share else {
            return nil
        }

        let record = try await context.database.record(for: reference.recordID)
        return record as? CKShare
    }

    /// Checks that the current account owns the zone of the context.
    ///
    /// - Throws: ``HouseholdRepositoryError/notZoneOwner(ownerName:)`` otherwise.
    private static func validateZoneOwnership(
        context: HouseholdContext
    ) throws {
        guard context.zoneID.ownerName == CKCurrentUserDefaultName else {
            throw HouseholdRepositoryError.notZoneOwner(
                ownerName: context.zoneID.ownerName
            )
        }
    }

    /// The fixed record ID of the household record in a zone.
    private static func householdRecordID(
        in zoneID: CKRecordZone.ID
    ) -> CKRecord.ID {
        CKRecord.ID(
            recordName: "household",
            zoneID: zoneID
        )
    }

    /// Validates a `Household` record and converts it to ``HouseholdInfo``.
    ///
    /// - Throws: ``HouseholdRepositoryError/invalidRecordType(expected:actual:)``,
    ///   ``HouseholdRepositoryError/corruptedRecord(field:)`` or
    ///   ``HouseholdRepositoryError/invalidTimeZone(identifier:)``.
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
