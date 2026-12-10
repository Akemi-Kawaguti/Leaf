//
//  CollaborationSummary.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Foundation
import CloudKit

/// A resident together with the number of completions credited to their account.
struct ResidentContribution: Identifiable, Equatable, Sendable {
    /// The resident to display (name, avatar, color).
    let resident: ResidentProfile
    /// Completions credited to the resident's iCloud account. Zero when the
    /// account has none in the period.
    let completionCount: Int

    /// The resident's record ID, which identifies this entry.
    var id: CKRecord.ID { resident.id }

    /// Creates the entry of a resident.
    ///
    /// - Parameters:
    ///   - resident: The resident.
    ///   - completionCount: How many tasks the resident completed.
    init(resident: ResidentProfile, completionCount: Int) {
        self.resident = resident
        self.completionCount = completionCount
    }
}

/// The collaboration chart data: one entry per resident, plus completions that
/// belong to accounts without a resident profile.
struct CollaborationSummary: Equatable, Sendable {
    /// Every resident of the household, including those with zero completions.
    /// Sorted by completions (highest first), then by name.
    let contributions: [ResidentContribution]

    /// Completions whose account has no `Resident` in the list, keyed by the
    /// account record name. This happens when someone completed a task but has
    /// not finished their profile, or left the household. They are kept so the
    /// UI can show "account without a profile" instead of silently dropping them.
    let unmatchedCounts: [String: Int]

    /// Sum of `unmatchedCounts`.
    var unmatchedTotal: Int {
        unmatchedCounts.values.reduce(0, +)
    }

    /// Creates the summary.
    ///
    /// - Parameters:
    ///   - contributions: One entry per resident.
    ///   - unmatchedCounts: Completions by accounts that match no resident, keyed by account record name.
    init(contributions: [ResidentContribution], unmatchedCounts: [String: Int]) {
        self.contributions = contributions
        self.unmatchedCounts = unmatchedCounts
    }
}
