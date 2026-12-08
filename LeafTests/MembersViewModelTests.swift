//
//  MembersViewModelTests.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//

import CloudKit
import Foundation
import Testing
@testable import Leaf

private final class FakeResidentRepository: ResidentRepositoryProtocol, @unchecked Sendable {
    var residentsToReturn: [ResidentProfile] = []
    var currentResident: ResidentProfile?
    var shouldThrowOnFetch = false

    func currentResidentRecordID(
        in context: HouseholdContext
    ) async throws -> CKRecord.ID {
        CKRecord.ID(recordName: "resident-test", zoneID: context.zoneID)
    }

    func getOrCreateCurrentResident(
        draft: ResidentDraft,
        householdID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> ResidentProfile {
        if let existing = currentResident {
            return existing
        }
        let created = ResidentProfile(
            id: CKRecord.ID(recordName: "resident-created", zoneID: context.zoneID),
            name: draft.name ?? "Residente",
            color: draft.color ?? "postItGreen",
            avatar: draft.avatar ?? Face.avatar1.assetName,
            accountRecordName: "_test_account",
            householdID: householdID
        )
        currentResident = created
        residentsToReturn.append(created)
        return created
    }

    func fetchCurrentResident(
        in context: HouseholdContext
    ) async throws -> ResidentProfile? {
        if shouldThrowOnFetch {
            throw URLError(.notConnectedToInternet)
        }
        return currentResident
    }

    func updateCurrentResident(
        draft: ResidentDraft,
        in context: HouseholdContext
    ) async throws -> ResidentProfile {
        guard var existing = currentResident else {
            throw URLError(.resourceUnavailable)
        }
        if let name = draft.name {
            existing = ResidentProfile(
                id: existing.id,
                name: name,
                color: draft.color ?? existing.color,
                avatar: draft.avatar ?? existing.avatar,
                accountRecordName: existing.accountRecordName,
                householdID: existing.householdID
            )
        }
        currentResident = existing
        return existing
    }

    func fetchResidents(
        householdID: CKRecord.ID,
        cursor: CKQueryOperation.Cursor?,
        limit: Int?,
        in context: HouseholdContext
    ) async throws -> ResidentPage {
        if shouldThrowOnFetch {
            throw URLError(.notConnectedToInternet)
        }
        return ResidentPage(residents: residentsToReturn, nextCursor: nil)
    }
}
