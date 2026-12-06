//
//  CloudKitTaskRepositoryTests.swift
//  LeafTests
//
//  Created by João Cláudio dos Santos Souza on 05/12/26.
//

import Testing
import CloudKit
import Foundation
@testable import Leaf

@Suite("CloudKit task repository")
struct CloudKitTaskRepositoryTests {

    @Test("A new task starts pending and uses the provided record ID")
    func newTaskHasPendingStatusAndUsesProvidedID() {
        let repository = CloudKitTaskRepository()
        let zoneID = CKRecordZone(zoneName: "Household").zoneID
        let taskID = CKRecord.ID(recordName: "wash-dishes", zoneID: zoneID)
        let draft = ChoreDraft(
            title: "Wash the dishes",
            iconKey: "dish",
            scheduledDate: nil,
            isPriority: false,
            repeatDays: []
        )

        let record = repository.makeTaskRecord(from: draft, id: taskID)

        #expect(record.recordType == "Task")
        #expect(record["status"] as? String == "pending")
        #expect(record.recordID == taskID)
    }

    @Test("A new task preserves the fields from its draft")
    func newTaskPreservesDraftFields() {
        let repository = CloudKitTaskRepository()
        let zoneID = CKRecordZone(zoneName: "Household").zoneID
        let taskID = CKRecord.ID(recordName: "water-plants", zoneID: zoneID)
        let scheduledDate = Date(timeIntervalSince1970: 1_800_000_000)
        let draft = ChoreDraft(
            title: "Water the plants",
            iconKey: "plant",
            scheduledDate: scheduledDate,
            isPriority: true,
            repeatDays: [.monday, .thursday]
        )

        let record = repository.makeTaskRecord(from: draft, id: taskID)

        #expect(record["title"] as? String == draft.title)
        #expect(record["iconKey"] as? String == draft.iconKey)
        #expect((record["priority"] as? NSNumber)?.boolValue == draft.isPriority)
        #expect(record["scheduledDate"] as? Date == scheduledDate)

        let storedDays = record["repeatDays"] as? [String]
        #expect(storedDays == [WeekDay.monday.rawValue, WeekDay.thursday.rawValue])
    }
}

@Suite("CloudKit household integration", .serialized)
struct CloudKitHolseholdIntegrationTests {
    
    @Test("Creating a household adds the Household zone to the private database")
    @MainActor
    func creatingHouseholdAddsZoneToPrivateDatabase() async throws {
        let repository = CloudKitTaskRepository()
        let container = CKContainer.default()
        let privateDatabase = container.privateCloudDatabase

        let privateZonesBefore = try await privateDatabase.allRecordZones()
        let sharedZonesBefore = try await container.sharedCloudDatabase.allRecordZones()

        try #require(
            !privateZonesBefore.contains { $0.zoneID.zoneName == "Household" },
            "This test requires an account without an owned household."
        )
        try #require(
            !sharedZonesBefore.contains { $0.zoneID.zoneName == "Household" },
            "This test requires an account without a shared household."
        )

        let expectedZoneID = CKRecordZone(zoneName: "Household").zoneID

        try await repository.createHousehold()

        do {
            let zones = try await privateDatabase.allRecordZones()
            #expect(zones.contains { $0.zoneID == expectedZoneID })
        } catch {
            Issue.record(error)
        }

        _ = try await privateDatabase.deleteRecordZone(withID: expectedZoneID)
    }
    
    @Test("A resident who already participates cannot create another household")
    @MainActor
    func creatingHouseholdThrowsWhenUserAlreadyParticipates() async {
        let repository = CloudKitTaskRepository()
        let sharedZoneID = CKRecordZone.ID(
            zoneName: "Household",
            ownerName: "household-owner"
        )

        await #expect(throws: CloudKitError.alreadyParticipatesInHousehold) {
            try await repository.createHousehold(
                lookupZone: { scope in
                    scope == .shared ? sharedZoneID : nil
                },
                saveZone: { _ in
                    Issue.record("A resident who already participates must not create a zone.")
                }
            )
        }
    }
    
    @Test("Creating household succeeds without saving another one when user already owns one")
    @MainActor
    func creatingHouseholdSucceedsWithoutSavingWhenUserAlreadyOwnsOne() async throws {
        let repository = CloudKitTaskRepository()
        let privateZoneID = CKRecordZone.ID(
            zoneName: "Household",
            ownerName: "house-owner"
        )
        
        try await repository.createHousehold(
            lookupZone: { scope in
                scope == .private ? privateZoneID : nil
            },
            saveZone: { _ in
                Issue.record("Saving a new zone was unexpected because the user already owns a household.")
            }
        )
    }
    
    @Test("Preparing a share saves it on the existing household zone")
    @MainActor
    func preparingShareSavesItOnExistingHouseholdZone() async throws {
        let repository = CloudKitTaskRepository()
        let database = CKContainer.default().privateCloudDatabase
        let zone = CKRecordZone(zoneName: "Household")

        let existingZones = try await database.allRecordZones()
        try #require(
            !existingZones.contains { $0.zoneID == zone.zoneID },
            "This test requires an account without an existing household zone."
        )

        let savedZone = try await database.save(zone)

        do {
            let share = try await repository.prepareHouseholdShare()

            let reloadedZone = try await database.recordZone(for: savedZone.zoneID)
            let shareReference = try #require(reloadedZone.share)

            #expect(share.recordID.zoneID == savedZone.zoneID)
            #expect(shareReference.recordID == share.recordID)
        } catch {
            Issue.record(error)
        }

        _ = try await database.deleteRecordZone(withID: savedZone.zoneID)
    }
    
    @Test("Preparing a share throws when the user has no household")
    @MainActor
    func preparingShareThrowsWhenHouseholdIsMissing() async throws {
        let repository = CloudKitTaskRepository()
        let database = CKContainer.default().privateCloudDatabase
        let zones = try await database.allRecordZones()

        try #require(
            !zones.contains { $0.zoneID.zoneName == "Household" },
            "This test requires a private database without a Household zone."
        )

        await #expect(throws: CloudKitError.cannotFindHousehold) {
            _ = try await repository.prepareHouseholdShare()
        }
    }
}
