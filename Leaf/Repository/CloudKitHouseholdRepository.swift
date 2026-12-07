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
    init(container: CKContainer = .default()) { self.container = container }
    
    func getOrCreateHousehold( name: String, timeZone: TimeZone, adminResidentID: CKRecord.ID, in context: HouseholdContext
    ) async throws -> HouseholdInfo { fatalError("Implementar") }
    
    func getOrCreateCurrentResident( draft: ResidentDraft, householdID: CKRecord.ID, in context: HouseholdContext
    ) async throws -> ResidentProfile {
        try Self.validateZoneMatch(householdID: householdID, context: context)
        let validatedDraft = try Self.validateDraftForCreation(draft)
        let currentAccountID = try await container.userRecordID()
        let accountRecordName = currentAccountID.recordName
        let residentRecordID = Self.residentRecordID( forAccountRecordName: accountRecordName, in: context.zoneID )
        if let existingRecord = try await fetchExistingRecord(
            withID: residentRecordID, in: context.database ) {
            return try Self.makeResidentProfile(from: existingRecord)
        }
        let newRecord = CKRecord(recordType: "Resident", recordID: residentRecordID)
        newRecord["accountRecordName"] = accountRecordName as CKRecordValue
        newRecord["household"] = CKRecord.Reference(recordID: householdID, action: .none)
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
    
    func fetchCurrentResident( in context: HouseholdContext
    ) async throws -> ResidentProfile? { fatalError("Implementar") }
    
    func updateCurrentResident( draft: ResidentDraft, in context: HouseholdContext
    ) async throws -> ResidentProfile { fatalError("Implementar") }
    
    func fetchResidents( householdID: CKRecord.ID, in context: HouseholdContext
    ) async throws -> [ResidentProfile] { fatalError("Implementar") }

    private static func validateZoneMatch( householdID: CKRecord.ID, context: HouseholdContext
    ) throws {
        guard householdID.zoneID == context.zoneID else {
            throw HouseholdRepositoryError.zoneMismatch(
                expected: context.zoneID,
                actual: householdID.zoneID
            )
        }
    }
    
    private static func validateDraftForCreation( _ draft: ResidentDraft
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
        return (name: trimmedName, color: trimmedColor, avatar: trimmedAvatar)
    }
    
    private static func residentRecordID (forAccountRecordName accountRecordName: String, in zoneID: CKRecordZone.ID
    ) -> CKRecord.ID { CKRecord.ID(recordName: "resident-\(accountRecordName)", zoneID: zoneID) }
    
    private func fetchExistingRecord (withID recordID: CKRecord.ID,  in database: CKDatabase
    ) async throws -> CKRecord? {
        do {
            return try await database.record(for: recordID)
        } catch let ckError as CKError where ckError.code == .unknownItem {
            return nil
        }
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
        let color = (record["color"] as? String) ?? ""
        let avatar = (record["avatar"] as? String) ?? ""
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

