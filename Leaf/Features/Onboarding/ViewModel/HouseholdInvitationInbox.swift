//
//  HouseholdInvitationInbox.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import Foundation
import CloudKit

@MainActor
@Observable
final class HouseholdInvitationInbox {
    static let shared = HouseholdInvitationInbox()

    struct Invitation: Identifiable {
        let id = UUID()
        let metadata: CKShare.Metadata
    }

    private(set) var pending: Invitation?

    func receive(_ metadata: CKShare.Metadata) {
        if pending?.metadata.share.recordID == metadata.share.recordID {
            return
        }

        pending = Invitation(metadata: metadata)
    }

    func clear(id: UUID) {
        if pending?.id == id {
            pending = nil
        }
    }
}
