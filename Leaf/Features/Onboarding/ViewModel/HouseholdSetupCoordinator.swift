//
//  HouseholdSetupCoordinator.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Foundation
import CloudKit

/// Whether the current account owns the household or joined one through a share.
enum HouseholdRole: Equatable, Sendable {
    /// The account owns the household zone, in its private database.
    case owner
    /// The account joined the household through a share, in its shared database.
    case participant
}

/// A piece of information that setup still needs from the user.
enum SetupInput: Hashable, Sendable {
    /// The resident's name, color and avatar.
    case profile
    /// The household name (owner only).
    case householdName
}

/// Everything that exists once setup is finished.
struct HouseholdSetupResult: Equatable, Sendable {
    /// Whether the account owns the household or joined it.
    let role: HouseholdRole
    /// The database and zone of the household.
    let context: HouseholdContext
    /// The household record.
    let household: HouseholdInfo
    /// The current account's resident profile.
    let resident: ResidentProfile
}

/// Where household setup stands after a call to `resume()`.
enum HouseholdSetupStatus: Equatable, Sendable {

    /// The account has no household zone. The owner flow starts with
    /// `CloudKitTaskRepository.createHousehold()`.
    case noHousehold

    /// The zone exists, but data from the user is missing. Whatever is already
    /// saved is kept; fill in the draft and call `resume()` again.
    case needsInput(Set<SetupInput>, role: HouseholdRole)

    /// A participant joined, but the owner has not created the household
    /// record yet. The participation is kept; call `resume()` again later
    /// (for example when a household change notification arrives).
    case waitingForOwner(context: HouseholdContext)

    /// The household record and the account's resident both exist.
    case completed(HouseholdSetupResult)
}

/// Completes household and resident setup for both entry flows.
///
/// ## Owner
/// After `createHousehold()` created the zone: the household record is created
/// with the owner's resident as administrator, then the owner's resident.
///
/// ## Participant
/// After the invitation was accepted: the household record is read from the
/// shared zone and the participant's own resident is created there.
///
/// ## Resuming
/// `resume()` ignores what earlier calls returned. It reads what exists in
/// CloudKit and creates only what is missing, so it is safe to call after any
/// of these: `createHousehold()` (even when the zone already existed),
/// `acceptHouseholdInvitation(_:)` (even when it returned early because the
/// invitation was already accepted), app launch, and a change notification.
/// Calls are serialized by the actor, and the record IDs are deterministic, so
/// overlapping attempts converge on the same records.
actor HouseholdSetupCoordinator {

    private let contextResolver: any HouseholdContextResolving
    private let households: any HouseholdRepositoryProtocol
    private let residents: any ResidentRepositoryProtocol
    private let draftStore: any OnboardingDraftStoring

    /// Creates a coordinator with the given dependencies.
    ///
    /// Use ``live(container:draftStore:)`` or ``shared`` in the app. Tests can
    /// inject their own implementations.
    init(
        contextResolver: any HouseholdContextResolving,
        households: any HouseholdRepositoryProtocol,
        residents: any ResidentRepositoryProtocol,
        draftStore: any OnboardingDraftStoring
    ) {
        self.contextResolver = contextResolver
        self.households = households
        self.residents = residents
        self.draftStore = draftStore
    }

    /// A coordinator wired to the CloudKit implementations.
    static func live(
        container: CKContainer = .default(),
        draftStore: any OnboardingDraftStoring = UserDefaultsOnboardingDraftStore()
    ) -> HouseholdSetupCoordinator {
        let residentRepository = CloudKitResidentRepository(container: container)

        return HouseholdSetupCoordinator(
            contextResolver: CloudKitHouseholdContextResolver(container: container),
            households: CloudKitHouseholdRepository(residentRepository: residentRepository),
            residents: residentRepository,
            draftStore: draftStore
        )
    }

    /// The default coordinator for the app.
    static let shared = HouseholdSetupCoordinator.live()

    // MARK: - Draft

    /// The draft saved on this device, if any.
    func currentDraft() -> OnboardingDraft? {
        draftStore.load()
    }

    /// Saves what the user has filled in so far. Does not touch CloudKit.
    func saveDraft(_ draft: OnboardingDraft) {
        draftStore.save(draft)
    }

    // MARK: - Resume

    /// Creates whatever is missing and reports where setup stands.
    ///
    /// The saved draft is deleted only when the result is `.completed`.
    ///
    /// - Throws: `HouseholdRepositoryError` for CloudKit failures such as
    ///   `.networkUnavailable` or `.permissionFailure`. Nothing already saved
    ///   is lost, so the call can simply be repeated.
    func resume() async throws -> HouseholdSetupStatus {
        guard let context = try await contextResolver.currentContext() else {
            return .noHousehold
        }

        let draft = draftStore.load()

        let status: HouseholdSetupStatus
        if context.database.databaseScope == .shared {
            status = try await resumeAsParticipant(in: context, draft: draft)
        } else {
            status = try await resumeAsOwner(in: context, draft: draft)
        }

        if case .completed = status {
            draftStore.clear()
        }

        return status
    }

    // MARK: - Owner

    /// Creates the household record and the owner's resident when they are missing.
    ///
    /// The household is created first, so it can name the owner's resident as its administrator.
    private func resumeAsOwner(
        in context: HouseholdContext,
        draft: OnboardingDraft?
    ) async throws -> HouseholdSetupStatus {
        async let residentRead = residents.fetchCurrentResident(in: context)
        async let houseRead = households.fetchHousehold(in: context)

        let (existingResident, existingHousehold) = try await (
            residentRead,
            houseRead
        )

        let householdName = Self.cleaned(draft?.householdName)

        var missing = Set<SetupInput>()
        if existingHousehold == nil && householdName == nil {
            missing.insert(.householdName)
        }
        if existingResident == nil && draft?.resident.isComplete != true {
            missing.insert(.profile)
        }
        guard missing.isEmpty else {
            return .needsInput(missing, role: .owner)
        }

        let household: HouseholdInfo
        if let existingHousehold {
            household = existingHousehold
        } else if let householdName {
            let adminResidentID = try await residents.currentResidentRecordID(in: context)
            let timeZone = draft.flatMap { TimeZone(identifier: $0.timeZoneIdentifier) } ?? .current

            household = try await households.getOrCreateHousehold(
                name: householdName,
                timeZone: timeZone,
                adminResidentID: adminResidentID,
                in: context
            )
        } else {
            return .needsInput([.householdName], role: .owner)
        }

        let resident: ResidentProfile
        if let existingResident {
            resident = existingResident
        } else if let residentDraft = draft?.resident, residentDraft.isComplete {
            resident = try await residents.getOrCreateCurrentResident(
                draft: residentDraft,
                householdID: household.id,
                in: context
            )
        } else {
            return .needsInput([.profile], role: .owner)
        }

        return .completed(
            HouseholdSetupResult(
                role: .owner,
                context: context,
                household: household,
                resident: resident
            )
        )
    }

    // MARK: - Participant

    /// Creates the participant's resident once the owner has created the household record.
    private func resumeAsParticipant(
        in context: HouseholdContext,
        draft: OnboardingDraft?
    ) async throws -> HouseholdSetupStatus {
        guard let household = try await households.fetchHousehold(in: context) else {
            return .waitingForOwner(context: context)
        }

        let resident: ResidentProfile
        if let existingResident = try await residents.fetchCurrentResident(in: context) {
            resident = existingResident
        } else if let residentDraft = draft?.resident, residentDraft.isComplete {
            resident = try await residents.getOrCreateCurrentResident(
                draft: residentDraft,
                householdID: household.id,
                in: context
            )
        } else {
            return .needsInput([.profile], role: .participant)
        }

        return .completed(
            HouseholdSetupResult(
                role: .participant,
                context: context,
                household: household,
                resident: resident
            )
        )
    }

    // MARK: - Helpers

    /// Returns the trimmed value, or `nil` if it is `nil` or blank.
    private static func cleaned(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }

        return trimmed
    }
}
