//
//  CollaborationLinkerTests.swift
//  LeafTests
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Testing
import CloudKit
import Foundation
@testable import Leaf

@Suite("Collaboration linker")
struct CollaborationLinkerTests {

    private let zoneID = CKRecordZone.ID(
        zoneName: "Household",
        ownerName: CKCurrentUserDefaultName
    )

    private func resident(name: String, account: String) -> ResidentProfile {
        ResidentProfile(
            id: CKRecord.ID(recordName: "resident-\(account)", zoneID: zoneID),
            name: name,
            color: "green",
            avatar: "Avatar1",
            accountRecordName: account,
            householdID: CKRecord.ID(recordName: "household", zoneID: zoneID)
        )
    }

    private func accountKey(_ account: String, zone: CKRecordZone.ID? = nil) -> CKRecord.ID {
        CKRecord.ID(recordName: account, zoneID: zone ?? CKRecordZone.default().zoneID)
    }

    @Test("Three completions by Bruno's account reach Bruno's resident and Ana appears with zero")
    func linksCountsAndKeepsResidentsWithZero() {
        let ana = resident(name: "Ana", account: "account-ana")
        let bruno = resident(name: "Bruno", account: "account-bruno")

        let summary = CollaborationLinker.link(
            residents: [ana, bruno],
            counts: [accountKey("account-bruno"): 3]
        )

        #expect(summary.contributions.map(\.resident) == [bruno, ana])
        #expect(summary.contributions.map(\.completionCount) == [3, 0])
        #expect(summary.unmatchedCounts.isEmpty)
    }

    @Test("Matching uses the account record name, not the zone inside the key")
    func ignoresZoneInsideTheKey() {
        let bruno = resident(name: "Bruno", account: "account-bruno")
        let otherZone = CKRecordZone.ID(zoneName: "Other", ownerName: "someone")

        let summary = CollaborationLinker.link(
            residents: [bruno],
            counts: [accountKey("account-bruno", zone: otherZone): 2]
        )

        #expect(summary.contributions.first?.completionCount == 2)
    }

    @Test("Two residents with the same name stay separate because matching ignores names")
    func doesNotMatchByName() {
        let first = resident(name: "Alex", account: "account-first")
        let second = resident(name: "Alex", account: "account-second")

        let summary = CollaborationLinker.link(
            residents: [first, second],
            counts: [accountKey("account-second"): 5, accountKey("account-first"): 1]
        )

        #expect(summary.contributions.map(\.resident) == [second, first])
        #expect(summary.contributions.map(\.completionCount) == [5, 1])
    }

    @Test("Counts from an account without a profile are reported, not dropped")
    func reportsUnmatchedAccounts() {
        let ana = resident(name: "Ana", account: "account-ana")

        let summary = CollaborationLinker.link(
            residents: [ana],
            counts: [accountKey("account-ana"): 1, accountKey("account-stranger"): 4]
        )

        #expect(summary.contributions.map(\.completionCount) == [1])
        #expect(summary.unmatchedCounts == ["account-stranger": 4])
        #expect(summary.unmatchedTotal == 4)
    }

    @Test("Keys that share a record name are added together")
    func sumsKeysWithTheSameRecordName() {
        let bruno = resident(name: "Bruno", account: "account-bruno")
        let otherZone = CKRecordZone.ID(zoneName: "Other", ownerName: "someone")

        let summary = CollaborationLinker.link(
            residents: [bruno],
            counts: [
                accountKey("account-bruno"): 2,
                accountKey("account-bruno", zone: otherZone): 3
            ]
        )

        #expect(summary.contributions.first?.completionCount == 5)
    }

    @Test("Equal counts are ordered by name")
    func ordersByNameWhenCountsTie() {
        let carla = resident(name: "Carla", account: "account-carla")
        let ana = resident(name: "ana", account: "account-ana")

        let summary = CollaborationLinker.link(residents: [carla, ana], counts: [:])

        #expect(summary.contributions.map(\.resident.name) == ["ana", "Carla"])
    }

    @Test("A resident listed twice appears once")
    func removesDuplicateResidents() {
        let ana = resident(name: "Ana", account: "account-ana")

        let summary = CollaborationLinker.link(
            residents: [ana, ana],
            counts: [accountKey("account-ana"): 2]
        )

        #expect(summary.contributions.count == 1)
        #expect(summary.contributions.first?.completionCount == 2)
    }

    @Test("No residents and no counts gives an empty summary")
    func emptyInput() {
        let summary = CollaborationLinker.link(residents: [], counts: [:])

        #expect(summary.contributions.isEmpty)
        #expect(summary.unmatchedCounts.isEmpty)
    }
}
