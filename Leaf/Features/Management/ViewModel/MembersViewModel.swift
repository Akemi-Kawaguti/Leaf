//
//  MembersViewModel.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import CloudKit
import Foundation
import Observation

/// The household members shown on the management screen, and the admin-only
/// "remove members" mode.
///
/// Only the administrator can enter the removal mode. The administrator can
/// never be removed, so the removal marker is not offered for them.
@MainActor
@Observable
final class MembersViewModel {

    /// The household members: the current user first, then the others by name.
    private(set) var members: [ResidentProfile] = []
    /// Whether the members are loading.
    private(set) var isLoading = false
    /// The error of the last load, if it failed.
    private(set) var loadError: (any Error)?
    /// The error of the last removal, if it failed.
    private(set) var removalError: (any Error)?

    /// Whether the removal mode is on (the red markers are visible).
    private(set) var isRemovalModeActive = false

    /// The member currently being removed, while the request is running.
    private(set) var removingMemberID: CKRecord.ID?

    /// The member the confirmation alert is asking about.
    private(set) var memberPendingRemoval: ResidentProfile?
    
    private(set) var isDeletingHousehold = false

    /// The current user's resident profile. Updated after the profile is edited.
    private(set) var currentResident: ResidentProfile

    /// Whether a profile change is being saved.
    private(set) var isSavingProfile = false

    /// Whether the current user is the administrator of a household they own.
    /// Same rule as `AddMembersViewModel.canInvite`.
    let canManageMembers: Bool

    private let household: HouseholdInfo
    private let context: HouseholdContext
    private let residents: any ResidentRepositoryProtocol
    private let households: any HouseholdRepositoryProtocol
    private var latestLoadID: UUID?

    @MainActor
    /// Creates the view model for a management session.
    ///
    /// - Parameters:
    ///   - session: The loaded household session.
    ///   - residents: The resident repository. Defaults to ``CloudKitResidentRepository``.
    ///   - households: The household repository. Defaults to ``CloudKitHouseholdRepository``.
    init(
        session: ManagementSession,
        residents: (any ResidentRepositoryProtocol)? = nil,
        households: (any HouseholdRepositoryProtocol)? = nil
    ) {
        self.household = session.household
        self.context = session.context
        self.currentResident = session.currentResident
        self.residents = residents ?? CloudKitResidentRepository()
        self.households = households ?? CloudKitHouseholdRepository()
        self.canManageMembers = session.context.database.databaseScope == .private
            && session.context.zoneID == session.household.id.zoneID
            && session.currentResident.householdID == session.household.id
            && session.currentResident.id == session.household.adminResidentID
    }

    // MARK: - Reading

    /// The name to display: "Você" for the current user.
    func displayName(for member: ResidentProfile) -> String {
        isCurrent(member) ? "Você" : member.name
    }

    /// Whether `member` is the current user.
    func isCurrent(_ member: ResidentProfile) -> Bool {
        member.id == currentResident.id
    }

    /// Whether the removal marker is offered for `member`.
    func canRemove(_ member: ResidentProfile) -> Bool {
        canManageMembers && member.id != household.adminResidentID
    }

    /// Loads every member of the household.
    ///
    /// The current user is always in the list, even when the query has not caught
    /// up with a recent save yet.
    func load() async {
        let loadID = UUID()
        latestLoadID = loadID
        isLoading = true
        loadError = nil

        do {
            var loaded = try await residents.fetchAllResidents(
                householdID: household.id,
                in: context
            )

            guard latestLoadID == loadID else { return }

            // A query can lag behind a write. The current user always exists.
            if !loaded.contains(where: { $0.id == currentResident.id }) {
                loaded.append(currentResident)
            }

            members = sorted(loaded)
        } catch {
            if latestLoadID == loadID && !Task.isCancelled {
                loadError = error
            }
        }

        if latestLoadID == loadID {
            isLoading = false
        }
    }

    // MARK: - Removal

    /// Turns the removal markers on. Does nothing for non-administrators.
    func startRemovalMode() {
        guard canManageMembers, members.contains(where: canRemove) else { return }

        removalError = nil
        isRemovalModeActive = true
    }

    /// Turns the removal markers off.
    func finishRemovalMode() {
        isRemovalModeActive = false
        memberPendingRemoval = nil
    }

    /// Opens the confirmation for `member`. Only works in the removal mode.
    func requestRemoval(of member: ResidentProfile) {
        guard isRemovalModeActive, canRemove(member), removingMemberID == nil else { return }

        memberPendingRemoval = member
    }

    /// Closes the removal confirmation without removing anyone.
    func cancelRemoval() {
        memberPendingRemoval = nil
    }

    /// Removes `member` from the household after the user confirmed.
    ///
    /// The member is passed in, instead of read from `memberPendingRemoval`,
    /// because the alert clears the pending member as it closes.
    func confirmRemoval(_ member: ResidentProfile) async {
        guard canRemove(member), removingMemberID == nil else { return }

        memberPendingRemoval = nil
        removingMemberID = member.id
        removalError = nil

        do {
            try await households.removeResident(member, from: household, in: context)
            members.removeAll { $0.id == member.id }

            if !members.contains(where: canRemove) {
                isRemovalModeActive = false
            }
        } catch {
            removalError = error
        }

        removingMemberID = nil
    }

    /// Clears ``removalError`` after it was shown.
    func clearRemovalError() {
        removalError = nil
    }

    // MARK: - Helpers

    /// The current user first, then the others by name.
    private func sorted(_ residents: [ResidentProfile]) -> [ResidentProfile] {
        residents.sorted { lhs, rhs in
            if isCurrent(lhs) != isCurrent(rhs) {
                return isCurrent(lhs)
            }

            let order = lhs.name.localizedCaseInsensitiveCompare(rhs.name)
            if order != .orderedSame {
                return order == .orderedAscending
            }

            return lhs.id.recordName < rhs.id.recordName
        }
    }
    
    // MARK: - Profile

    /// Saves a new name and avatar for the current user.
    ///
    /// The post-it color follows the avatar (see ``Face/postItColor``). The
    /// profile is stored in the household zone, so every member sees the change
    /// the next time they load the residents.
    ///
    /// - Parameters:
    ///   - name: The new name. Surrounding whitespace is removed.
    ///   - face: The chosen avatar.
    /// - Throws: `.missingRequiredName` for a blank name, or the repository error.
    func updateProfile(name: String, face: Face) async throws {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw HouseholdRepositoryError.missingRequiredName
        }

        guard !isSavingProfile else { throw CancellationError() }

        isSavingProfile = true
        defer { isSavingProfile = false }

        let draft = ResidentDraft(
            name: trimmedName,
            color: face.postItColor,
            avatar: face.assetName
        )
        let updated = try await residents.updateCurrentResident(draft: draft, in: context)

        currentResident = updated

        var updatedMembers = members.filter { $0.id != updated.id }
        updatedMembers.append(updated)
        members = sorted(updatedMembers)
    }

    // MARK: - Household

    /// Deletes the household for everyone. Only the administrator can do it.
    ///
    /// - Throws: ``HouseholdRepositoryError/notHouseholdAdmin`` for anyone else, or the repository error.
    func deleteHousehold() async throws {
        guard canManageMembers else {
            throw HouseholdRepositoryError.notHouseholdAdmin
        }

        guard !isDeletingHousehold else { throw CancellationError() }

        isDeletingHousehold = true
        defer { isDeletingHousehold = false }

        try await households.deleteHousehold(household, in: context)
    }
}
