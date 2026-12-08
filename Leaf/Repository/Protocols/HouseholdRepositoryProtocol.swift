//
//  HouseholdRepositoryProtocol.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// Reads and creates the `Household` record that describes a residence.
///
/// The record lives in the household zone with the fixed record name
/// `"household"`, so every zone has at most one. All operations receive the
/// database and zone through a `HouseholdContext` and report failures as
/// `HouseholdRepositoryError`.
///
/// ## Administrator versus sharing permissions
/// The record stores the administrator in `adminResident`. That is a Leaf
/// concept used by the app to decide what to show. It grants no CloudKit
/// permission. What each person can do in the shared zone comes only from the
/// `CKShare` (for example `.allowReadWrite` chosen in the sharing sheet).
/// Compare `HouseholdInfo.adminResidentID` with `ResidentProfile.id` to answer
/// "is this resident the administrator?".
protocol HouseholdRepositoryProtocol: Sendable {

    /// Returns the household record of the zone, or `nil` if it was not created yet.
    ///
    /// Residents who joined through a share use this to read the household
    /// name and the time zone (`HouseholdInfo.timeZone`) the task repository
    /// needs for daily queries.
    ///
    /// - Throws: `HouseholdRepositoryError.corruptedRecord` or
    ///   `.invalidTimeZone` if the stored record is incomplete, plus the
    ///   mapped CloudKit errors.
    func fetchHousehold(
        in context: HouseholdContext
    ) async throws -> HouseholdInfo?

    /// Creates the household record, or returns the existing one unchanged.
    ///
    /// Repeating the call never creates a second record and never overwrites
    /// the stored name, time zone or administrator. It also works when the zone
    /// exists but an earlier attempt failed before saving the record.
    ///
    /// Only the zone owner can create the household, and `adminResidentID`
    /// must be the owner's own resident record ID, obtained from
    /// `ResidentRepositoryProtocol.currentResidentRecordID(in:)`.
    ///
    /// - Parameters:
    ///   - name: The household name. Surrounding whitespace is trimmed.
    ///   - timeZone: Stored as `timeZoneIdentifier`. The household time zone
    ///     is the single source for "what day is it" in task queries.
    ///   - adminResidentID: Record ID of the administrator's resident record.
    ///     The resident record does not need to exist yet.
    /// - Throws: `.notZoneOwner`, `.adminResidentMismatch`, `.zoneMismatch`,
    ///   `.missingRequiredName`, or a mapped CloudKit error.
    func getOrCreateHousehold(
        name: String,
        timeZone: TimeZone,
        adminResidentID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> HouseholdInfo

    /// Removes a resident from the household. Only the administrator can do this.
    ///
    /// Deletes the resident's `Resident` record and removes their account from
    /// the household `CKShare`, so they lose access to the zone. Repeating the
    /// call for a resident that is already gone succeeds.
    ///
    /// The tasks and completions the person created are not deleted. They stay
    /// in the household, and their account no longer matches a resident (see
    /// `CollaborationSummary.unmatchedCounts`).
    ///
    /// - Parameters:
    ///   - resident: The resident to remove.
    ///   - household: The household the resident belongs to. Its
    ///     `adminResidentID` identifies the administrator.
    /// - Throws: `.cannotRemoveAdministrator` if `resident` is the administrator,
    ///   `.notZoneOwner` and `.notHouseholdAdmin` if the current account is not
    ///   the administrator, `.zoneMismatch`, or a mapped CloudKit error.
    func removeResident(
        _ resident: ResidentProfile,
        from household: HouseholdInfo,
        in context: HouseholdContext
    ) async throws
    
    /// Permanently deletes the household zone and all records it contains.
    func deleteHousehold(_ household: HouseholdInfo, in context: HouseholdContext) async throws

}
