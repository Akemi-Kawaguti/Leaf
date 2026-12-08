//
//  Addmembers.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import CloudKit
import Foundation
import Observation

@MainActor
@Observable
final class AddMembersViewModel {
    private(set) var shareToPresent: CKShare?
    private(set) var isPreparing = false
    private(set) var invitationError: (any Error)?

    let canInvite: Bool

    private let repository: any TaskRepositoryProtocol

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

    func dismissInvitation() {
        shareToPresent = nil
    }
}

//
