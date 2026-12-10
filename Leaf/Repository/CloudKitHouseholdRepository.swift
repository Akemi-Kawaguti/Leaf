//
//  CloudKitHouseholdRepository.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// Reads and writes the `Household` record in CloudKit.
///
/// The record lives in the household zone, in the private database for the owner and in the shared database for participants.
struct CloudKitHouseholdRepository: HouseholdRepositoryProtocol {
    
    private let residentRepository: any ResidentRepositoryProtocol
    
    /// Creates the repository with a custom resident repository, for example in tests.
    ///
    /// - Parameter residentRepository: The repository used to find the current resident.
    init(residentRepository: any ResidentRepositoryProtocol) {
        self.residentRepository = residentRepository
    }
    
    /// Creates the repository for a CloudKit container.
    ///
    /// - Parameter container: The container that holds the household data. Defaults to the app's container.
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
    
    /// Returns the household of the zone, or `nil` if it does not exist yet.
    ///
    /// - Parameter context: The database and zone to read.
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
            
            #if DEBUG
                        let scope = context.database.databaseScope == .shared ? "Shared" : "Private"
                        let zone = record.recordID.zoneID
                        
                        print("""
            [Leaf] Leitura da residência
            Banco: \(scope)
            Zona: \(zone.zoneName)
            Proprietário da zona: \(zone.ownerName)
            Record name: \(record.recordID.recordName)
            Record type: \(record.recordType)
            Campos: \(record.allKeys().sorted())
            """)
            #endif
            
            return try Self.makeHouseholdInfo(from: record)
        }
    }
    
    /// Returns the household of the zone, creating it if it does not exist.
    ///
    /// If the household already exists it is returned unchanged.
    ///
    /// - Parameters:
    ///   - name: The household name.
    ///   - timeZone: The time zone that the whole household uses.
    ///   - adminResidentID: The record ID of the resident who administers the household.
    ///   - context: The database and zone where the household is stored.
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
                let winnerRecord: CKRecord

                if let server = ckError.serverRecord, server.recordID == householdRecordID {
                    winnerRecord = server
                } else {
                    winnerRecord = try await context.database.record(for: householdRecordID)
                }
                return try Self.makeHouseholdInfo(from: winnerRecord)
            }
        }
    }
    
    /// Removes a resident from the household. Only the administrator can do it.
    ///
    /// Deletes the `Resident` record and removes the person from the zone share. Tasks and completions stay. Removing someone twice is not an error.
    ///
    /// - Throws: `.notHouseholdAdmin`, `.cannotRemoveAdministrator`, `.zoneMismatch` or a mapped CloudKit error.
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
    
    /// Permanently deletes the household zone and every record in it. Only the administrator can do it.
    ///
    /// - Throws: `.notHouseholdAdmin`, `.recordNotFound` or a mapped CloudKit error.
    func deleteHousehold(
        _ household: HouseholdInfo,
        in context: HouseholdContext
    ) async throws {
        try CloudKitSupport.validateZoneMatch(recordID: household.id, context: context)
        try Self.validateZoneOwnership(context: context)
        
        guard context.database.databaseScope == .private,
              context.zoneID.zoneName == "Household" else {
            throw HouseholdRepositoryError.notHouseholdAdmin
        }
        
        async let residentIDRead = residentRepository.currentResidentRecordID(
            in: context
        )
        
        guard let savedHousehold = try await fetchHousehold(in: context),
              savedHousehold.id == household.id else {
            throw HouseholdRepositoryError.recordNotFound(household.id)
        }
        
        let currentResidentID = try await residentIDRead
        
        guard currentResidentID == savedHousehold.adminResidentID else {
            throw HouseholdRepositoryError.notHouseholdAdmin
        }
        
        try await CloudKitSupport.performCloudKitOperation {
            _ = try await context.database.deleteRecordZone(withID: context.zoneID)
        }
    }
    
    // MARK: - Private Helpers
    
    private static func fetchShare(in context: HouseholdContext) async throws -> CKShare? {
        let zone = try await context.database.recordZone(for: context.zoneID)
        
        guard let reference = zone.share else {
            return nil
        }
        
        let record = try await context.database.record(for: reference.recordID)
        return record as? CKShare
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
