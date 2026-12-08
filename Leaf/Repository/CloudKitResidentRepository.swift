//
//  CloudKitResidentRepository.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit
import os

/// Reads and writes `Resident` records in CloudKit.
///
/// Invalid records are skipped and logged with `os.Logger` instead of making
/// a whole list fail.
struct CloudKitResidentRepository: ResidentRepositoryProtocol {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Leaf",
        category: "CloudKitResidentRepository"
    )

    private let container: CKContainer

    /// Creates a repository that uses the given CloudKit container.
    init(container: CKContainer = .default()) {
        self.container = container
    }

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
                let winnerRecord = try await context.database.record(for: targetID)
                return try Self.makeResidentProfile(from: winnerRecord)
            }
        }
    }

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

                rawResults = try await context.database.records(
                    matching: query,
                    inZoneWith: context.zoneID,
                    desiredKeys: nil,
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

    /// Checks that a draft has every field required to create a profile.
    ///
    /// - Returns: The trimmed name, color and avatar.
    /// - Throws: ``HouseholdRepositoryError/missingRequiredName`` or
    ///   ``HouseholdRepositoryError/missingRequiredProfileFields``.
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

    /// Copies the non-`nil` fields of a draft into a record, trimmed.
    ///
    /// - Throws: ``HouseholdRepositoryError/missingRequiredName`` or
    ///   ``HouseholdRepositoryError/missingRequiredProfileFields`` if a supplied
    ///   field is blank.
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

    /// The record ID of an account's resident: `"resident-"` followed by the account record name.
    ///
    /// The ID is deterministic across devices and retries, so concurrent
    /// creations converge on one record. It does not depend on the resident
    /// name, which can change over time.
    private static func residentRecordID(
        forAccountRecordName accountRecordName: String,
        in zoneID: CKRecordZone.ID
    ) -> CKRecord.ID {
        CKRecord.ID(
            recordName: "resident-\(accountRecordName)",
            zoneID: zoneID
        )
    }

    /// Validates a `Resident` record and converts it to ``ResidentProfile``.
    ///
    /// - Throws: ``HouseholdRepositoryError/invalidRecordType(expected:actual:)``
    ///   or ``HouseholdRepositoryError/corruptedRecord(field:)``.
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
