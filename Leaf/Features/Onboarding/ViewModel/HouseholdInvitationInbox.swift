//
//  HouseholdInvitationInbox.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import Foundation
import CloudKit

/// Holds the household invitation that the app received, until it is accepted or dismissed.
@MainActor
@Observable
final class HouseholdInvitationInbox {
    /// The inbox shared by the whole app.
    static let shared = HouseholdInvitationInbox()

    /// An invitation that is waiting for the user.
    struct Invitation: Identifiable {
        /// Identifies this invitation, so a new one with the same share can be told apart.
        let id = UUID()
        /// The metadata of the share, needed to accept it.
        let metadata: CKShare.Metadata
    }

    private(set) var pending: Invitation?

    /// Stores an invitation. The same share received twice is kept once.
    func receive(_ metadata: CKShare.Metadata) {
        if pending?.metadata.share.recordID == metadata.share.recordID {
            return
        }

        pending = Invitation(metadata: metadata)
    }

    /// Removes the invitation with this ID. Another invitation that arrived meanwhile stays.
    func clear(id: UUID) {
        if pending?.id == id {
            pending = nil
        }
    }
}
