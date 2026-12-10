//
//  CloudKitResidentRepository.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit
import os

/// Reads and writes the `Resident` records of a household in CloudKit.
///
/// The record ID is `"resident-"` plus the iCloud account's record name, so one account always has the same profile.
struct CloudKitResidentRepository: ResidentRepositoryProtocol {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Leaf",
        category: "CloudKitResidentRepository"
    )

    private let container: CKContainer

    /// Creates the repository for a CloudKit container.
    ///
    /// - Parameter container: The container that holds the household data. Defaults to the app's container.
    init(container: CKContainer = .default()) {
        self.container = container
    }

    /// The record ID of the current account's resident in the zone. The record may not exist yet.
    func currentResidentRecordID(
        in context: HouseholdContext
    ) async throws -> CKRecord.ID {
        try await CloudKitSupport.performCloudKitOperation {
            let currentAccountID = try await container.userRecordID()
            return Self.residentRecordID(
                forAccountRecordName: currentAccountID.recordName,
                in: context.zoneID
            )
        }
    }

    /// Returns the current account's resident, creating it from the draft if it does not exist.
    func getOrCreateCurrentResident(
        draft: ResidentDraft,
        householdID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> ResidentProfile {
        try CloudKitSupport.validateZoneMatch(
            recordID: householdID,
            context: context
        )

        var residentRecordID: CKRecord.ID?

        return try await CloudKitSupport.performCloudKitOperation(recordID: residentRecordID) {
            let currentAccountID = try await container.userRecordID()
            let accountRecordName = currentAccountID.recordName
            let targetID = Self.residentRecordID(
                forAccountRecordName: accountRecordName,
                in: context.zoneID
            )
            residentRecordID = targetID

            if let existingRecord = try await CloudKitSupport.fetchExistingRecord(
                withID: targetID,
                in: context.database
            ) {
                return try Self.makeResidentProfile(from: existingRecord)
            }

            let validatedDraft = try Self.validateDraftForCreation(draft)

            let newRecord = CKRecord(
                recordType: "Resident",
                recordID: targetID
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
                let winnerRecord: CKRecord

                if let server = ckError.serverRecord, server.recordID == targetID {
                    winnerRecord = server
                } else {
                    winnerRecord = try await context.database.record(for: targetID)
                }
                return try Self.makeResidentProfile(from: winnerRecord)
            }
        }
    }

    /// Returns the current account's resident, or `nil` if it does not exist.
    func fetchCurrentResident(
        in context: HouseholdContext
    ) async throws -> ResidentProfile? {
        var residentRecordID: CKRecord.ID?

        return try await CloudKitSupport.performCloudKitOperation(recordID: residentRecordID) {
            let targetID = try await currentResidentRecordID(in: context)
            residentRecordID = targetID

            guard let existingRecord = try await CloudKitSupport.fetchExistingRecord(
                withID: targetID,
                in: context.database
            ) else {
                return nil
            }

            return try Self.makeResidentProfile(from: existingRecord)
        }
    }

    /// Changes only the fields present in the draft and returns the saved resident.
    ///
    /// - Throws: `.recordNotFound` if the profile does not exist, or a mapped CloudKit error.
    func updateCurrentResident(
        draft: ResidentDraft,
        in context: HouseholdContext
    ) async throws -> ResidentProfile {
        var residentRecordID: CKRecord.ID?

        return try await CloudKitSupport.performCloudKitOperation(recordID: residentRecordID) {
            let targetID = try await currentResidentRecordID(in: context)
            residentRecordID = targetID

            let record = try await context.database.record(for: targetID)

            if draft.name == nil && draft.color == nil && draft.avatar == nil {
                return try Self.makeResidentProfile(from: record)
            }

            try Self.applyDraft(draft, to: record)
            let savedRecord = try await context.database.save(record)
            return try Self.makeResidentProfile(from: savedRecord)
        }
    }

    /// Returns one page of the household's residents. See ``ResidentRepositoryProtocol/fetchResidents(householdID:cursor:limit:in:)``.
    func fetchResidents(
        householdID: CKRecord.ID,
        cursor: CKQueryOperation.Cursor?,
        limit: Int?,
        in context: HouseholdContext
    ) async throws -> ResidentPage {
        try CloudKitSupport.validateZoneMatch(
            recordID: householdID,
            context: context
        )

        let pageLimit: Int
        if let limit {
            pageLimit = max(1, limit)
        } else {
            pageLimit = CKQueryOperation.maximumResults
        }

        return try await CloudKitSupport.performCloudKitOperation {
            let rawResults: (
                matchResults: [(CKRecord.ID, Result<CKRecord, Error>)],
                queryCursor: CKQueryOperation.Cursor?
            )

            if let cursor {
                rawResults = try await context.database.records(
                    continuingMatchFrom: cursor,
                    desiredKeys: nil,
                    resultsLimit: pageLimit
                )
            } else {
                let householdRef = CKRecord.Reference(
                    recordID: householdID,
                    action: .none
                )
                let predicate = NSPredicate(
                    format: "household == %@",
                    householdRef
                )
                let query = CKQuery(
                    recordType: "Resident",
                    predicate: predicate
                )
                
                let keys = [
                    "name",
                    "avatar",
                    "color",
                    "household",
                    "accountRecordName"
                ]

                rawResults = try await context.database.records(
                    matching: query,
                    inZoneWith: context.zoneID,
                    desiredKeys: keys,
                    resultsLimit: pageLimit
                )
            }

            var residents: [ResidentProfile] = []
            residents.reserveCapacity(rawResults.matchResults.count)

            // Skip malformed or failed individual records instead of failing the whole page
            // so valid residents still render in the list and collaboration chart.
            for (recordID, itemResult) in rawResults.matchResults {
                switch itemResult {
                case .success(let record):
                    do {
                        let profile = try Self.makeResidentProfile(from: record)
                        residents.append(profile)
                    } catch {
                        Self.logger.warning(
                            "Skipping invalid Resident record \(recordID.recordName, privacy: .private): \(String(describing: error), privacy: .private)"
                        )
                    }
                case .failure(let itemError):
                    Self.logger.warning(
                        "Skipping failed Resident record \(recordID.recordName, privacy: .private): \(itemError.localizedDescription, privacy: .private)"
                    )
                }
            }

            return ResidentPage(
                residents: residents,
                nextCursor: rawResults.queryCursor
            )
        }
    }

    // MARK: - Private Helpers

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

    private static func applyDraft(
        _ draft: ResidentDraft,
        to record: CKRecord
    ) throws {
        if let draftName = draft.name {
            let trimmedName = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else {
                throw HouseholdRepositoryError.missingRequiredName
            }
            record["name"] = trimmedName as CKRecordValue
        }

        if let draftColor = draft.color {
            let trimmedColor = draftColor.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedColor.isEmpty else {
                throw HouseholdRepositoryError.missingRequiredProfileFields
            }
            record["color"] = trimmedColor as CKRecordValue
        }

        if let draftAvatar = draft.avatar {
            let trimmedAvatar = draftAvatar.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedAvatar.isEmpty else {
                throw HouseholdRepositoryError.missingRequiredProfileFields
            }
            record["avatar"] = trimmedAvatar as CKRecordValue
        }
    }

    // Resident recordName is "resident-" + userRecordID().recordName.
    // Deterministic across devices and retries so concurrent creations converge on one record.
    // Independent of resident name, which can change over time.
    private static func residentRecordID(
        forAccountRecordName accountRecordName: String,
        in zoneID: CKRecordZone.ID
    ) -> CKRecord.ID {
        CKRecord.ID(
            recordName: "resident-\(accountRecordName)",
            zoneID: zoneID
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
