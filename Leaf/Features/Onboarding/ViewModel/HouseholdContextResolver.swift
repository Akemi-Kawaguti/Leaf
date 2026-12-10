//
//  HouseholdContextResolver.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Foundation
import CloudKit

/// Finds which database and zone hold the current account's household.
protocol HouseholdContextResolving: Sendable {

    /// The household context, or `nil` if the account has no household zone yet.
    ///
    /// A zone shared with the account (participant) takes precedence over an
    /// owned zone, matching the one-household-per-account rule.
    func currentContext() async throws -> HouseholdContext?
}

/// Looks for the zone named `"Household"` in the shared and then the private database.
///
/// This repeats the lookup that `CloudKitTaskRepository` keeps private
/// (`findHouseholdZoneID(in:)` and `resolveHousehold()`), so this branch does
/// not touch the tasks file. After integration both can share one lookup; see
/// `Docs/HouseholdIntegration.md`.
struct CloudKitHouseholdContextResolver: HouseholdContextResolving {

    /// The name of the household zone.
    static let zoneName = "Household"

    private let container: CKContainer

    /// Creates a resolver for the given CloudKit container.
    init(container: CKContainer = .default()) {
        self.container = container
    }

    /// The household context of the signed-in account, or `nil` if it has no household zone.
    func currentContext() async throws -> HouseholdContext? {
        try await CloudKitSupport.performCloudKitOperation {
            let sharedDatabase = container.sharedCloudDatabase
            let privateDatabase = container.privateCloudDatabase

            async let ownedZoneID = Self.householdZoneID(in: privateDatabase)

            if let zoneID = try await Self.householdZoneID(in: sharedDatabase) {
                return HouseholdContext(database: sharedDatabase, zoneID: zoneID)
            }

            if let zoneID = try await ownedZoneID {
                return HouseholdContext(database: privateDatabase, zoneID: zoneID)
            }

            return nil
        }
    }

    /// Returns the ID of the household zone in a database, or `nil` if it has none.
    private static func householdZoneID(in database: CKDatabase) async throws -> CKRecordZone.ID? {
        let zones = try await database.allRecordZones()
        return zones.first { $0.zoneID.zoneName == zoneName }?.zoneID
    }
}
