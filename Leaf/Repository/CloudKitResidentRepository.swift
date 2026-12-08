//
//  CloudKitResidentRepository.swift
//  Leaf
//
//  Created by Tais Akemi on 2026/12/08.
//


//
//  CloudKitResidentRepository.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit
import os

struct CloudKitResidentRepository: ResidentRepositoryProtocol {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Leaf",
        category: "CloudKitResidentRepository"
    )

    private let container: CKContainer

    init(container: CKContainer = .default()) {
        self.container = container
    }

    func currentResidentRecordID(
        in context: HouseholdContext
    ) async throws -> CKRecord.ID {
        try await performCloudKitOperation {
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
        try Self.validateZoneMatch(
            recordID: householdID,
            context: context
        )

        var residentRecordID: CKRecord.ID?

        return try await performCloudKitOperation(recordID: residentRecordID) {
            let currentAccountID = try await container.userRecordID()
            let accountRecordName = currentAccountID.recordName
            let targetID = Self.residentRecordID(
                forAccountRecordName: accountRecordName,
                in: context.zoneID
            )
            residentRecordID = targetID

            if let existingRecord = try await fetchExistingRecord(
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

        return try await performCloudKitOperation(recordID: residentRecordID) {
            let targetID = try await currentResidentRecordID(in: context)
            residentRecordID = targetID

            guard let existingRecord = try await fetchExistingRecord(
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

        return try await performCloudKitOperation(recordID: residentRecordID) {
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
        try Self.validateZoneMatch(
            recordID: householdID,
            context: context
        )

        let pageLimit: Int
        if let limit {
            pageLimit = max(1, limit)
        } else {
            pageLimit = CKQueryOperation.maximumResults
        }

        return try await performCloudKitOperation {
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
    // Persists accountRecordName to match completionCounts(during:) account keys.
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