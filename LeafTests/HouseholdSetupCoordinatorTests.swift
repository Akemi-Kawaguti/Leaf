//
//  HouseholdSetupCoordinatorTests.swift
//  LeafTests
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Testing
import CloudKit
import Foundation
@testable import Leaf

// MARK: - Fakes

/// Behaves like `CloudKitHouseholdRepository`: creating twice keeps the first record.
@MainActor
private final class FakeHouseholdRepository: HouseholdRepositoryProtocol {
    
    func removeResident(_ resident: Leaf.ResidentProfile, from household: Leaf.HouseholdInfo, in context: Leaf.HouseholdContext) async throws {
    }
    
    private(set) var stored: HouseholdInfo?
    private(set) var createCalls = 0
    private(set) var lastAdminResidentID: CKRecord.ID?

    init(stored: HouseholdInfo? = nil) {
        self.stored = stored
    }

    func fetchHousehold(in context: HouseholdContext) async throws -> HouseholdInfo? {
        stored
    }

    func getOrCreateHousehold(
        name: String,
        timeZone: TimeZone,
        adminResidentID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> HouseholdInfo {
        if let stored {
            return stored
        }

        createCalls += 1
        lastAdminResidentID = adminResidentID

        let info = HouseholdInfo(
            id: CKRecord.ID(recordName: "household", zoneID: context.zoneID),
            name: name,
            createdAt: Date(),
            adminResidentID: adminResidentID,
            timeZoneIdentifier: timeZone.identifier
        )
        stored = info
        return info
    }
    
    func deleteHousehold(
        _ household: HouseholdInfo,
        in context: HouseholdContext
    ) async throws {
        guard stored?.id == household.id, household.id.zoneID == context.zoneID else {
            throw HouseholdRepositoryError.recordNotFound(household.id)
        }

        stored = nil
    }
}

/// Behaves like `CloudKitResidentRepository` for a single account.
@MainActor
private final class FakeResidentRepository: ResidentRepositoryProtocol {
    let accountRecordName: String
    private(set) var stored: ResidentProfile?
    private(set) var createCalls = 0

    init(accountRecordName: String, stored: ResidentProfile? = nil) {
        self.accountRecordName = accountRecordName
        self.stored = stored
    }

    func currentResidentRecordID(in context: HouseholdContext) async throws -> CKRecord.ID {
        CKRecord.ID(recordName: "resident-\(accountRecordName)", zoneID: context.zoneID)
    }

    func getOrCreateCurrentResident(
        draft: ResidentDraft,
        householdID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> ResidentProfile {
        if let stored {
            return stored
        }

        guard draft.isComplete,
              let name = draft.name,
              let color = draft.color,
              let avatar = draft.avatar else {
            throw HouseholdRepositoryError.missingRequiredProfileFields
        }

        createCalls += 1

        let profile = ResidentProfile(
            id: CKRecord.ID(recordName: "resident-\(accountRecordName)", zoneID: context.zoneID),
            name: name,
            color: color,
            avatar: avatar,
            accountRecordName: accountRecordName,
            householdID: householdID
        )
        stored = profile
        return profile
    }

    func fetchCurrentResident(in context: HouseholdContext) async throws -> ResidentProfile? {
        stored
    }

    func updateCurrentResident(
        draft: ResidentDraft,
        in context: HouseholdContext
    ) async throws -> ResidentProfile {
        let recordID = try await currentResidentRecordID(in: context)
        throw HouseholdRepositoryError.recordNotFound(recordID)
    }

    func fetchResidents(
        householdID: CKRecord.ID,
        cursor: CKQueryOperation.Cursor?,
        limit: Int?,
        in context: HouseholdContext
    ) async throws -> ResidentPage {
        ResidentPage(residents: stored.map { [$0] } ?? [], nextCursor: nil)
    }
}

private struct FakeContextResolver: HouseholdContextResolving {
    let context: HouseholdContext?

    func currentContext() async throws -> HouseholdContext? {
        context
    }
}

// MARK: - Tests

@MainActor
@Suite("Household setup coordinator")
struct HouseholdSetupCoordinatorTests {

    private let zoneID = CKRecordZone.ID(zoneName: "Household", ownerName: CKCurrentUserDefaultName)

    private var ownerContext: HouseholdContext {
        HouseholdContext(database: CKContainer.default().privateCloudDatabase, zoneID: zoneID)
    }

    private var participantContext: HouseholdContext {
        HouseholdContext(
            database: CKContainer.default().sharedCloudDatabase,
            zoneID: CKRecordZone.ID(zoneName: "Household", ownerName: "owner-account")
        )
    }

    private let completeDraft = OnboardingDraft(
        resident: ResidentDraft(name: "Ana", color: "green", avatar: "Avatar1"),
        householdName: "Casa da Ana",
        timeZoneIdentifier: "America/Sao_Paulo"
    )

    private func makeStore() -> UserDefaultsOnboardingDraftStore {
        UserDefaultsOnboardingDraftStore(suiteName: "leaf.tests.\(UUID().uuidString)")
    }

    private func makeCoordinator(
        context: HouseholdContext?,
        households: FakeHouseholdRepository,
        residents: FakeResidentRepository,
        store: UserDefaultsOnboardingDraftStore
    ) -> HouseholdSetupCoordinator {
        HouseholdSetupCoordinator(
            contextResolver: FakeContextResolver(context: context),
            households: households,
            residents: residents,
            draftStore: store
        )
    }

    // MARK: Owner

    @Test("Without a household zone there is nothing to set up")
    func noZone() async throws {
        let coordinator = makeCoordinator(
            context: nil,
            households: FakeHouseholdRepository(),
            residents: FakeResidentRepository(accountRecordName: "account-ana"),
            store: makeStore()
        )

        #expect(try await coordinator.resume() == .noHousehold)
    }

    @Test("The owner gets a household whose administrator is the owner's resident")
    func ownerCompletesSetup() async throws {
        let households = FakeHouseholdRepository()
        let residents = FakeResidentRepository(accountRecordName: "account-ana")
        let store = makeStore()
        store.save(completeDraft)
        let coordinator = makeCoordinator(
            context: ownerContext, households: households, residents: residents, store: store
        )

        let status = try await coordinator.resume()

        guard case .completed(let result) = status else {
            Issue.record("Expected a completed setup, got \(status)")
            return
        }
        #expect(result.role == .owner)
        #expect(result.household.name == "Casa da Ana")
        #expect(result.household.timeZoneIdentifier == "America/Sao_Paulo")
        #expect(result.household.adminResidentID == result.resident.id)
        #expect(result.resident.householdID == result.household.id)
        #expect(store.load() == nil)
    }

    @Test("Repeating the setup keeps one household and one resident")
    func ownerRepeatIsIdempotent() async throws {
        let households = FakeHouseholdRepository()
        let residents = FakeResidentRepository(accountRecordName: "account-ana")
        let store = makeStore()
        store.save(completeDraft)
        let coordinator = makeCoordinator(
            context: ownerContext, households: households, residents: residents, store: store
        )

        _ = try await coordinator.resume()
        store.save(completeDraft)
        let second = try await coordinator.resume()

        #expect(households.createCalls == 1)
        #expect(residents.createCalls == 1)
        guard case .completed = second else {
            Issue.record("Expected a completed setup, got \(second)")
            return
        }
    }

    @Test("A zone without household and without draft asks for the profile and the household name")
    func ownerNeedsInput() async throws {
        let households = FakeHouseholdRepository()
        let residents = FakeResidentRepository(accountRecordName: "account-ana")
        let coordinator = makeCoordinator(
            context: ownerContext, households: households, residents: residents, store: makeStore()
        )

        let status = try await coordinator.resume()

        #expect(status == .needsInput([.profile, .householdName], role: .owner))
        #expect(households.createCalls == 0)
        #expect(residents.createCalls == 0)
    }

    @Test("A retry after a failed first attempt creates only the missing resident")
    func ownerRecoversWhenOnlyHouseholdExists() async throws {
        let adminID = CKRecord.ID(recordName: "resident-account-ana", zoneID: zoneID)
        let existingHousehold = HouseholdInfo(
            id: CKRecord.ID(recordName: "household", zoneID: zoneID),
            name: "Casa da Ana",
            createdAt: Date(),
            adminResidentID: adminID,
            timeZoneIdentifier: "America/Sao_Paulo"
        )
        let households = FakeHouseholdRepository(stored: existingHousehold)
        let residents = FakeResidentRepository(accountRecordName: "account-ana")
        let store = makeStore()
        store.save(completeDraft)
        let coordinator = makeCoordinator(
            context: ownerContext, households: households, residents: residents, store: store
        )

        let status = try await coordinator.resume()

        guard case .completed(let result) = status else {
            Issue.record("Expected a completed setup, got \(status)")
            return
        }
        #expect(result.household == existingHousehold)
        #expect(households.createCalls == 0)
        #expect(residents.createCalls == 1)
    }

    @Test("A retry creates only the household when the resident already exists")
    func ownerRecoversWhenOnlyResidentExists() async throws {
        let existingResident = ResidentProfile(
            id: CKRecord.ID(recordName: "resident-account-ana", zoneID: zoneID),
            name: "Ana",
            color: "green",
            avatar: "Avatar1",
            accountRecordName: "account-ana",
            householdID: CKRecord.ID(recordName: "household", zoneID: zoneID)
        )
        let households = FakeHouseholdRepository()
        let residents = FakeResidentRepository(accountRecordName: "account-ana", stored: existingResident)
        let store = makeStore()
        store.save(OnboardingDraft(householdName: "Casa da Ana", timeZoneIdentifier: "America/Sao_Paulo"))
        let coordinator = makeCoordinator(
            context: ownerContext, households: households, residents: residents, store: store
        )

        let status = try await coordinator.resume()

        guard case .completed(let result) = status else {
            Issue.record("Expected a completed setup, got \(status)")
            return
        }
        #expect(result.resident == existingResident)
        #expect(households.createCalls == 1)
        #expect(residents.createCalls == 0)
    }

    // MARK: Participant

    @Test("Opening the invitation before filling the profile keeps the participation and asks for the profile")
    func participantNeedsProfile() async throws {
        let household = HouseholdInfo(
            id: CKRecord.ID(recordName: "household", zoneID: participantContext.zoneID),
            name: "Casa da Ana",
            createdAt: Date(),
            adminResidentID: CKRecord.ID(recordName: "resident-account-ana", zoneID: participantContext.zoneID),
            timeZoneIdentifier: "America/Sao_Paulo"
        )
        let households = FakeHouseholdRepository(stored: household)
        let residents = FakeResidentRepository(accountRecordName: "account-bruno")
        let store = makeStore()
        let coordinator = makeCoordinator(
            context: participantContext, households: households, residents: residents, store: store
        )

        let first = try await coordinator.resume()
        #expect(first == .needsInput([.profile], role: .participant))
        #expect(residents.createCalls == 0)

        await coordinator.saveDraft(
            OnboardingDraft(resident: ResidentDraft(name: "Bruno", color: "blue", avatar: "Avatar2"))
        )
        let second = try await coordinator.resume()

        guard case .completed(let result) = second else {
            Issue.record("Expected a completed setup, got \(second)")
            return
        }
        #expect(result.role == .participant)
        #expect(result.resident.name == "Bruno")
        #expect(result.resident.accountRecordName == "account-bruno")
        #expect(result.resident.householdID == household.id)
        #expect(households.createCalls == 0)
    }

    @Test("A participant never creates the household")
    func participantWaitsForOwner() async throws {
        let households = FakeHouseholdRepository()
        let residents = FakeResidentRepository(accountRecordName: "account-bruno")
        let store = makeStore()
        store.save(OnboardingDraft(resident: ResidentDraft(name: "Bruno", color: "blue", avatar: "Avatar2")))
        let context = participantContext
        let coordinator = makeCoordinator(
            context: context, households: households, residents: residents, store: store
        )

        let status = try await coordinator.resume()

        #expect(status == .waitingForOwner(context: context))
        #expect(households.createCalls == 0)
        #expect(residents.createCalls == 0)
        #expect(store.load() != nil)
    }

    @Test("A participant with an existing profile recovers it from an empty draft")
    func participantRecoversExistingProfile() async throws {
        let zone = participantContext.zoneID
        let household = HouseholdInfo(
            id: CKRecord.ID(recordName: "household", zoneID: zone),
            name: "Casa da Ana",
            createdAt: Date(),
            adminResidentID: CKRecord.ID(recordName: "resident-account-ana", zoneID: zone),
            timeZoneIdentifier: "America/Sao_Paulo"
        )
        let existing = ResidentProfile(
            id: CKRecord.ID(recordName: "resident-account-bruno", zoneID: zone),
            name: "Bruno",
            color: "blue",
            avatar: "Avatar2",
            accountRecordName: "account-bruno",
            householdID: household.id
        )
        let coordinator = makeCoordinator(
            context: participantContext,
            households: FakeHouseholdRepository(stored: household),
            residents: FakeResidentRepository(accountRecordName: "account-bruno", stored: existing),
            store: makeStore()
        )

        let status = try await coordinator.resume()

        guard case .completed(let result) = status else {
            Issue.record("Expected a completed setup, got \(status)")
            return
        }
        #expect(result.resident == existing)
    }
}

@MainActor
@Suite("Onboarding draft")
struct OnboardingDraftTests {

    @Test("A saved draft is read back unchanged and can be cleared")
    func roundTrip() {
        let store = UserDefaultsOnboardingDraftStore(suiteName: "leaf.tests.\(UUID().uuidString)")
        let draft = OnboardingDraft(
            resident: ResidentDraft(name: "Ana", color: "green", avatar: "Avatar3"),
            householdName: "Casa",
            timeZoneIdentifier: "America/Sao_Paulo"
        )

        store.save(draft)
        #expect(store.load() == draft)

        store.clear()
        #expect(store.load() == nil)
    }

    @Test("A profile draft is complete only with name, color and avatar")
    func completeness() {
        #expect(ResidentDraft(name: "Ana", color: "green", avatar: "Avatar1").isComplete)
        #expect(!ResidentDraft(name: "  ", color: "green", avatar: "Avatar1").isComplete)
        #expect(!ResidentDraft(name: "Ana", color: nil, avatar: "Avatar1").isComplete)
        #expect(!ResidentDraft(name: "Ana", color: "green", avatar: "").isComplete)
    }
}
