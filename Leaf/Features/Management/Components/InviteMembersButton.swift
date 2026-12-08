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
    
    var body: some View {
        Button("Convidar") {
            Task {
                do {
                    shareToPresent = try await repository.prepareHouseholdShare()
                } catch {
                    print("Failed to prepare household invitation: ", error)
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
    }
}

#Preview {
    InviteMembersButton(repository: CloudKitTaskRepository())
}
