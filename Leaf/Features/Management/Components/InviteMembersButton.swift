//
//  InviteMembersButton.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import SwiftUI
import CloudKit

/// A "Convidar" button that prepares the household share and presents the sharing sheet.
struct InviteMembersButton: View {
    
    /// The repository that prepares the household share.
    let repository: any TaskRepositoryProtocol
    
    @State private var shareToPresent: CKShare? = nil
    @State private var invitationError: String?
    
    /// The "Convidar" button and the sharing sheet.
    var body: some View {
        Button("Convidar") {
            Task {
                do {
                    shareToPresent = try await repository.prepareHouseholdShare()
                } catch {
                    invitationError = error.leafMessage
                }
            }
        }
        .sheet(isPresented: Binding(get: { shareToPresent != nil },
            set: { isPresented in
                if !isPresented {
                    shareToPresent = nil
                }
        })) {
            if let share = shareToPresent {
                HouseholdSharingView(share: share)
            }
        }
        .alert(
            "Não foi possível abrir o convite.",
            isPresented: Binding(
                get: { invitationError != nil },
                set: { if !$0 { invitationError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(invitationError ?? "")
        }
    }
}

#Preview {
    InviteMembersButton(repository: CloudKitTaskRepository())
}
