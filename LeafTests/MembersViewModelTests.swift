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

// MARK: - Edit profile

@MainActor
private final class StubHouseholdRepository: HouseholdRepositoryProtocol {
    func fetchHousehold(in context: HouseholdContext) async throws -> HouseholdInfo? { nil }

    func getOrCreateHousehold(
        name: String,
        timeZone: TimeZone,
        adminResidentID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> HouseholdInfo {
        throw URLError(.unsupportedURL)
    }

    func removeResident(
        _ resident: ResidentProfile,
        from household: HouseholdInfo,
        in context: HouseholdContext
    ) async throws {}

    func deleteHousehold(_ household: HouseholdInfo, in context: HouseholdContext) async throws {}
}

@MainActor
@Suite("Edit profile")
struct EditProfileTests {

    private let zoneID = CKRecordZone.ID(zoneName: "Household", ownerName: CKCurrentUserDefaultName)

    private func makeSession(current: ResidentProfile) -> ManagementSession {
        let context = HouseholdContext(
            database: CKContainer.default().privateCloudDatabase,
            zoneID: zoneID
        )
        let household = HouseholdInfo(
            id: CKRecord.ID(recordName: "household", zoneID: zoneID),
            name: "Casa",
            createdAt: Date(),
            adminResidentID: current.id,
            timeZoneIdentifier: "America/Sao_Paulo"
        )
        return ManagementSession(
            context: context,
            household: household,
            currentResident: current,
            currentAccountID: CKRecord.ID(recordName: "account"),
            timeZone: TimeZone(identifier: "America/Sao_Paulo") ?? .current
        )
    }

    private func makeCurrent() -> ResidentProfile {
        ResidentProfile(
            id: CKRecord.ID(recordName: "resident-test", zoneID: zoneID),
            name: "Ana",
            color: Face.avatar1.postItColor,
            avatar: Face.avatar1.assetName,
            accountRecordName: "account",
            householdID: CKRecord.ID(recordName: "household", zoneID: zoneID)
        )
    }

    @Test("updating the profile changes name, avatar and the matching color")
    func updateProfileChangesNameAvatarAndColor() async throws {
        let current = makeCurrent()
        let residents = FakeResidentRepository()
        residents.currentResident = current
        residents.residentsToReturn = [current]

        let viewModel = MembersViewModel(
            session: makeSession(current: current),
            residents: residents,
            households: StubHouseholdRepository()
        )
        await viewModel.load()

        try await viewModel.updateProfile(name: "  Ana Paula  ", face: .avatar4)

        #expect(viewModel.currentResident.name == "Ana Paula")
        #expect(viewModel.currentResident.avatar == "Avatar4")
        #expect(viewModel.currentResident.color == "postItBlue")
        #expect(viewModel.members.map(\.name) == ["Ana Paula"])
    }

    @Test("a blank name is rejected and nothing changes")
    func blankNameIsRejected() async {
        let current = makeCurrent()
        let residents = FakeResidentRepository()
        residents.currentResident = current

        let viewModel = MembersViewModel(
            session: makeSession(current: current),
            residents: residents,
            households: StubHouseholdRepository()
        )

        await #expect(throws: HouseholdRepositoryError.self) {
            try await viewModel.updateProfile(name: "   ", face: .avatar2)
        }
        #expect(viewModel.currentResident.name == "Ana")
    }
}
