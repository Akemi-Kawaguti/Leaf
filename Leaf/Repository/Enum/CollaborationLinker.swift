//
//  CollaborationLinker.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Foundation
import CloudKit

/// Connects completion counts to resident profiles for the collaboration chart.
///
/// `TaskRepositoryProtocol.completionCounts(during:)` returns counts keyed by
/// iCloud **account** record IDs. A resident's own record ID
/// (`ResidentProfile.id`) is a different identifier, so the link goes through
/// `ResidentProfile.accountRecordName`.
///
/// Usage:
/// ```swift
/// let counts = try await taskRepository.completionCounts(during: interval)
/// let residents = try await residentRepository.fetchAllResidents(householdID: householdID, in: context)
/// let summary = CollaborationLinker.link(residents: residents, counts: counts.counts)
/// ```
enum CollaborationLinker {

    /// Matches counts to residents by account record name.
    ///
    /// - Keys are compared by `recordName` only. The zone embedded in a
    ///   `CKRecord.ID` can differ between the value returned by
    ///   `userRecordID()` and the creator recorded on a record, while the
    ///   record name identifies the account.
    /// - Several keys with the same record name are added together.
    /// - Every resident appears in the result, with zero when there is no key.
    /// - Counts with no matching resident are returned in `unmatchedCounts`.
    /// - The resident name is never used to match.
    ///
    /// - Parameters:
    ///   - residents: All residents of the household.
    ///   - counts: The `counts` value returned by `completionCounts(during:)`.
    static func link(
        residents: [ResidentProfile],
        counts: [CKRecord.ID: Int]
    ) -> CollaborationSummary {
        var countsByAccount: [String: Int] = [:]
        for (accountID, count) in counts {
            countsByAccount[accountID.recordName, default: 0] += count
        }

        var seenResidentIDs = Set<CKRecord.ID>()
        var matchedAccounts = Set<String>()
        var contributions: [ResidentContribution] = []

        for resident in residents where seenResidentIDs.insert(resident.id).inserted {
            matchedAccounts.insert(resident.accountRecordName)
            contributions.append(
                ResidentContribution(
                    resident: resident,
                    completionCount: countsByAccount[resident.accountRecordName] ?? 0
                )
            )
        }

        contributions.sort(by: isOrderedBefore)

        let unmatched = countsByAccount.filter { !matchedAccounts.contains($0.key) }

        return CollaborationSummary(
            contributions: contributions,
            unmatchedCounts: unmatched
        )
    }

    /// Sorts contributions by completion count (highest first), then by name,
    /// then by record name so that the order is stable.
    private static func isOrderedBefore(
        _ lhs: ResidentContribution,
        _ rhs: ResidentContribution
    ) -> Bool {
        if lhs.completionCount != rhs.completionCount {
            return lhs.completionCount > rhs.completionCount
        }

        let nameOrder = lhs.resident.name.localizedCaseInsensitiveCompare(rhs.resident.name)
        if nameOrder != .orderedSame {
            return nameOrder == .orderedAscending
        }

        return lhs.resident.id.recordName < rhs.resident.id.recordName
    }
}
