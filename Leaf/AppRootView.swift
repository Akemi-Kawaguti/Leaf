//
//  AppRootView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import CloudKit
import SwiftUI

extension EnvironmentValues {
    /// The household setup result of the signed-in account, once onboarding is complete.
    ///
    /// Views read it with `@Environment(\.leafHousehold)` to get the household, the resident and the CloudKit context.
    @Entry var leafHousehold: HouseholdSetupResult? = nil
}

/// The root of the app.
///
/// Shows onboarding until the household is set up, then the main tabs. It also accepts household invitations received through the share link.
struct AppRootView: View {
    
    @State private var inbox = HouseholdInvitationInbox.shared
    @State private var selectedTab: MainTab = .home
    @State private var household: HouseholdSetupResult?
    @State private var flowID = UUID()
    
    @State private var invitationError: String?
    @State private var retryID = UUID()
    @Environment(\.scenePhase) private var scenePhase
    
    private let repository = CloudKitTaskRepository()
    
    private var showsMain: Bool {
        household != nil
    }
    
    private struct AcceptanceID: Hashable {
        /// The invitation being accepted, or `nil` when there is none.
        let invitationID: UUID?
        /// Changes on each retry so the acceptance task restarts.
        let retryID: UUID
    }
    
    /// The onboarding flow, the invitation states or the main tabs.
    var body: some View {
        Group {
            if inbox.pending != nil {
                if let invitationError {
                    ContentUnavailableView {
                        Label("Não foi possível entrar na residência",
                              systemImage: "person.2.slash")
                    } description: {
                        Text(invitationError)
                    } actions: {
                        Button("Tentar novamente") {
                            self.invitationError = nil
                            retryID = UUID()
                        }
                        
                        Button("Voltar", role: .cancel) {
                            if let invitation = inbox.pending {
                                inbox.clear(id: invitation.id)
                            }
                            self.invitationError = nil
                        }
                    }
                } else {
                    ProgressView("Aceitando convite…")
                }
            } else if let household {
                MainTabView(selectedTab: $selectedTab)
                    .environment(\.leafHousehold, household)
            } else {
                OnboardingFlowView { tab, result in
                    selectedTab = tab
                    household = result
                }
                .id(flowID)
            }
        }
        .task(id: AcceptanceID(
            invitationID: inbox.pending?.id,
            retryID: retryID
        )) {
            guard let invitation = inbox.pending else { return }
            await accept(invitation)
        }
        .task(id: showsMain) {
            guard showsMain else { return }
            await NotificationPermission.requestIfNeeded()
            await TaskNotificationService.shared.refresh()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && showsMain {
                TaskNotificationService.shared.refreshInBackground()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .CKAccountChanged)) { _ in
            retryID = UUID()
            invitationError = nil
            selectedTab = .home
            household = nil
            flowID = UUID()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .householdWasDeleted)
        ) { _ in
            selectedTab = .home
            household = nil
            flowID = UUID()
        }
    }
    
    @MainActor
    private func accept(_ invitation: HouseholdInvitationInbox.Invitation) async {
        invitationError = nil
        
        do {
            try await repository.acceptHouseholdInvitation(invitation.metadata)
            try Task.checkCancellation()
            
            guard inbox.pending?.id == invitation.id else { return }
            
            household = nil
            flowID = UUID()
            inbox.clear(id: invitation.id)
            
            NotificationCenter.default.post(
                name: .householdDatabaseDidChange,
                object: nil
            )
        } catch {
            guard !Task.isCancelled, inbox.pending?.id == invitation.id else {
                return
            }

            invitationError = error.leafMessage
        }
    }
}

#Preview {
    AppRootView()
}
