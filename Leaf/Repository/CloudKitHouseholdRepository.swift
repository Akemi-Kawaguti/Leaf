//
//  CloudKitHouseholdRepository.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

struct CloudKitHouseholdRepository: HouseholdRepositoryProtocol {

    private let container: CKContainer

    init(container: CKContainer = .default()) {
        self.container = container
    }

    func currentResidentRecordID(
        in context: HouseholdContext
    ) async throws -> CKRecord.ID {
        let currentAccountID = try await container.userRecordID()
        return Self.residentRecordID(
            forAccountRecordName: currentAccountID.recordName,
            in: context.zoneID
        )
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

        let expectedAdminID = try await currentResidentRecordID(in: context)
        guard adminResidentID == expectedAdminID else {
            throw HouseholdRepositoryError.adminResidentMismatch(
                expected: expectedAdminID,
                actual: adminResidentID
            )
        }

        let householdRecordID = Self.householdRecordID(in: context.zoneID)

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

    func getOrCreateCurrentResident(
        draft: ResidentDraft,
        householdID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> ResidentProfile {
        try Self.validateZoneMatch(
            recordID: householdID,
            context: context
        )

        let currentAccountID = try await container.userRecordID()
        let accountRecordName = currentAccountID.recordName
        let residentRecordID = Self.residentRecordID(
            forAccountRecordName: accountRecordName,
            in: context.zoneID
        )

        if let existingRecord = try await fetchExistingRecord(
            withID: residentRecordID,
            in: context.database
        ) {
            return try Self.makeResidentProfile(from: existingRecord)
        }

        let validatedDraft = try Self.validateDraftForCreation(draft)

        let newRecord = CKRecord(
            recordType: "Resident",
            recordID: residentRecordID
        )
        newRecord["accountRecordName"] = accountRecordName as CKRecordValue
        newRecord["household"] = CKRecord.Reference(
            recordID: householdID,
            action: .none
        )
        newRecord["name"] = validatedDraft.name as CKRecordValue
        newRecord["color"] = validatedDraft.color as CKRecordValue
        newRecord["avatar"] = validatedDraft.avatar as CKRecordValue

        do {
            let savedRecord = try await context.database.save(newRecord)
            return try Self.makeResidentProfile(from: savedRecord)
        } catch let ckError as CKError where ckError.code == .serverRecordChanged {
            let winnerRecord = try await context.database.record(for: residentRecordID)
            return try Self.makeResidentProfile(from: winnerRecord)
        }
    }

    func fetchCurrentResident(
        in context: HouseholdContext
    ) async throws -> ResidentProfile? {
        throw HouseholdRepositoryError.notImplemented
    }

    func updateCurrentResident(
        draft: ResidentDraft,
        in context: HouseholdContext
    ) async throws -> ResidentProfile {
        throw HouseholdRepositoryError.notImplemented
    }

    func fetchResidents(
        householdID: CKRecord.ID,
        cursor: CKQueryOperation.Cursor?,
        limit: Int?,
        in context: HouseholdContext
    ) async throws -> ResidentPage {
        throw HouseholdRepositoryError.notImplemented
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

    private static func validateDraftForCreation(
        _ draft: ResidentDraft
    ) throws -> (name: String, color: String, avatar: String) {
        let trimmedName = draft.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmedName.isEmpty else {
            throw HouseholdRepositoryError.missingRequiredName
        }

        let trimmedColor = draft.color?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedAvatar = draft.avatar?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmedColor.isEmpty, !trimmedAvatar.isEmpty else {
            throw HouseholdRepositoryError.missingRequiredProfileFields
        }

        return (
            name: trimmedName,
            color: trimmedColor,
            avatar: trimmedAvatar
        )
    }

    private static func householdRecordID(
        in zoneID: CKRecordZone.ID
    ) -> CKRecord.ID {
        CKRecord.ID(
            recordName: "household",
            zoneID: zoneID
        )
    }
    
    private static func residentRecordID(
        forAccountRecordName accountRecordName: String,
        in zoneID: CKRecordZone.ID
    ) -> CKRecord.ID {
        CKRecord.ID(
            recordName: "resident-\(accountRecordName)",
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

    private static func makeResidentProfile(from record: CKRecord) throws -> ResidentProfile {
        guard record.recordType == "Resident" else {
            throw HouseholdRepositoryError.invalidRecordType(
                expected: "Resident",
                actual: record.recordType
            )
        }

        guard let accountRecordName = record["accountRecordName"] as? String,
              !accountRecordName.isEmpty else {
            throw HouseholdRepositoryError.corruptedRecord(field: "accountRecordName")
        }

        guard let householdRef = record["household"] as? CKRecord.Reference else {
            throw HouseholdRepositoryError.corruptedRecord(field: "household")
        }

        guard let name = record["name"] as? String,
              !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw HouseholdRepositoryError.corruptedRecord(field: "name")
        }

        guard let color = record["color"] as? String,
              !color.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw HouseholdRepositoryError.corruptedRecord(field: "color")
        }

        guard let avatar = record["avatar"] as? String,
              !avatar.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw HouseholdRepositoryError.corruptedRecord(field: "avatar")
        }

        return ResidentProfile(
            id: record.recordID,
            name: name,
            color: color,
            avatar: avatar,
            accountRecordName: accountRecordName,
            householdID: householdRef.recordID
        )
    }
}
