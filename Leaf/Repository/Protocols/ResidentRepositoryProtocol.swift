//
//  ResidentRepositoryProtocol.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// Reads and writes the `Resident` records that represent the people in a household.
///
/// ## Identity
/// Two different identifiers exist and they are not interchangeable:
/// - `ResidentProfile.id` is the CloudKit record ID of the profile inside the
///   household zone (`"resident-" + account record name`). Use it to edit the
///   profile or to reference it from other records.
/// - `ResidentProfile.accountRecordName` is the iCloud account's
///   `userRecordID().recordName`. The keys returned by
///   `TaskRepositoryProtocol.completionCounts(during:)` are account IDs, so
///   match them with this value (see `CollaborationLinker`). Never use the
///   resident name to match.
///
/// The record ID is deterministic per account. That is what lets the same
/// person find the same profile from another iPhone, after renaming, and
/// makes two simultaneous creations converge on a single record.
protocol ResidentRepositoryProtocol: Sendable {

    /// The record ID the current account's resident has (or will have) in the zone.
    ///
    /// Pure computation plus one account lookup. It does not require the
    /// record to exist, which is what allows the household to name its
    /// administrator before the administrator's profile is saved.
    func currentResidentRecordID(
        in context: HouseholdContext
    ) async throws -> CKRecord.ID

    /// Returns the current account's resident, creating it from `draft` if absent.
    ///
    /// If the profile already exists it is returned unchanged and `draft` is
    /// not even validated, so a reinstall or a second iPhone can recover the
    /// profile with an empty draft. The draft is validated only when a new
    /// record must be created.
    ///
    /// - Throws: `.missingRequiredName` or `.missingRequiredProfileFields` when
    ///   creating from an incomplete draft, `.zoneMismatch`, or a mapped
    ///   CloudKit error. `.permissionFailure` usually means the share does not
    ///   allow this participant to write.
    func getOrCreateCurrentResident(
        draft: ResidentDraft,
        householdID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> ResidentProfile

    /// Returns the current account's resident, or `nil` if it does not exist.
    ///
    /// "Does not exist" (`nil`) is different from a connection problem, which
    /// throws `.networkUnavailable`.
    func fetchCurrentResident(
        in context: HouseholdContext
    ) async throws -> ResidentProfile?

    /// Changes only the fields present in `draft`; `nil` fields stay as saved.
    ///
    /// The record ID never changes. Throws `.recordNotFound` if the profile
    /// does not exist and `.saveConflict` if the record changed on the server
    /// while editing.
    func updateCurrentResident(
        draft: ResidentDraft,
        in context: HouseholdContext
    ) async throws -> ResidentProfile

    /// Returns one page of the household's residents.
    ///
    /// ## Pagination contract
    /// - Pass `cursor: nil` for the first page, then the previous page's
    ///   `nextCursor`. Stop only when `nextCursor` is `nil`.
    /// - A page can hold fewer residents than `limit` without being the last
    ///   one, because malformed or failed records are skipped and logged
    ///   instead of failing the whole list.
    /// - The order is the one the server returns. Sort in the UI if needed:
    ///   sorting each page separately would not give a sorted list.
    /// - Use `fetchAllResidents(householdID:in:)` when the whole list is needed.
    func fetchResidents(
        householdID: CKRecord.ID,
        cursor: CKQueryOperation.Cursor?,
        limit: Int?,
        in context: HouseholdContext
    ) async throws -> ResidentPage

}

extension ResidentRepositoryProtocol {

    /// Reads every page and returns all residents of the household.
    ///
    /// Residents are de-duplicated by record ID, so a repeated record across
    /// pages appears once. Intended for small lists such as a household.
    func fetchAllResidents(
        householdID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> [ResidentProfile] {
        var residents: [ResidentProfile] = []
        var seenIDs = Set<CKRecord.ID>()
        var cursor: CKQueryOperation.Cursor?

        repeat {
            let page = try await fetchResidents(
                householdID: householdID,
                cursor: cursor,
                limit: nil,
                in: context
            )

            for resident in page.residents where seenIDs.insert(resident.id).inserted {
                residents.append(resident)
            }

            cursor = page.nextCursor
        } while cursor != nil

        return residents
    }

}
