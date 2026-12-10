//
//  Addmembers.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import CloudKit
import Foundation
import Observation

/// Prepares the household share so the administrator can invite members.
@MainActor
@Observable
final class AddMembersViewModel {
    /// The share to present in ``HouseholdSharingView``, or `nil` while no invitation is open.
    private(set) var shareToPresent: CKShare?
    /// Whether the share is being prepared.
    private(set) var isPreparing = false
    /// The error of the last attempt to prepare the share, if it failed.
    private(set) var invitationError: (any Error)?

    /// Whether the current user can invite members.
    ///
    /// Only the administrator of a household they own, reached through the
    /// private database, can invite members.
    let canInvite: Bool

    private let repository: any TaskRepositoryProtocol
    
    /// Creates a view model for the given household and resident.
    init(
        repository: any TaskRepositoryProtocol,
        context: HouseholdContext,
        household: HouseholdInfo,
        currentResident: ResidentProfile
    ) {
        self.repository = repository
        self.canInvite = context.database.databaseScope == .private
            && context.zoneID == household.id.zoneID
            && currentResident.householdID == household.id
            && currentResident.id == household.adminResidentID
    }

    /// Fetches or creates the household share and stores it in ``shareToPresent``.
    ///
    /// Does nothing if the user cannot invite or a share is already being prepared.
    func prepareInvitation() async {
        guard canInvite, !isPreparing else { return }

        isPreparing = true
        invitationError = nil

        do {
            shareToPresent = try await repository.prepareHouseholdShare()
        } catch {
            shareToPresent = nil
            invitationError = error
            isPreparing = false
        }
        
        isPreparing = false
    }
    /// Closes the invitation.
    func dismissInvitation() {
        shareToPresent = nil
    }
    
    /// Clears the invitation error after it was shown.
    func clearInvitationError() {
        invitationError = nil
    }
}
