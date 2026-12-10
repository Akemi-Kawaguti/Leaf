//
//  AddMembersView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import CloudKit
import SwiftUI
import Combine

/// The last onboarding screen, where the user can invite the people they live with.
///
/// Shows the user's avatar and a button that opens the system sharing sheet
/// for the household.
struct AddMembersView: View {

    /// The repository that prepares the household share.
    let repository: any TaskRepositoryProtocol
    /// The name entered on the profile screen.
    let creatorName: String
    /// The avatar chosen on the profile screen.
    let creatorFace: Face
    /// The onboarding draft, used when the name or the avatar was not passed in.
    let draftStore: any OnboardingDraftStoring
    /// Called when the user finishes onboarding.
    let onFinish: () -> Void
    /// Loads the residents that joined, other than the current user.
    let loadOtherResidents: () async throws -> [ResidentProfile]
    
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var otherResidents: [ResidentProfile] = []
    @State private var membersLoadError: String?
    @State private var membersRefreshID = UUID()
    @State private var shareToPresent: CKShare?
    @State private var isPreparingInvite = false
    @State private var inviteError: String?

    /// Creates the screen.
    ///
    /// - Parameters:
    ///   - repository: The repository that prepares the household share.
    ///   - creatorName: The name entered on the profile screen.
    ///   - creatorFace: The avatar chosen on the profile screen.
    ///   - draftStore: The onboarding draft.
    ///   - onFinish: Called when the user finishes onboarding.
    init(
        repository: any TaskRepositoryProtocol,
        creatorName: String,
        creatorFace: Face,
        draftStore: any OnboardingDraftStoring = UserDefaultsOnboardingDraftStore(),
        loadOtherResidents: @escaping () async throws -> [ResidentProfile],
        onFinish: @escaping () -> Void
    ) {
        self.repository = repository
        self.creatorName = creatorName
        self.creatorFace = creatorFace
        self.draftStore = draftStore
        self.loadOtherResidents = loadOtherResidents
        self.onFinish = onFinish
    }

    /// The name to show: ``creatorName``, then the draft name, then "Você".
    private var resolvedName: String {
        let trimmed = creatorName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            return trimmed
        }
        if let draftName = draftStore.load()?.profileName, !draftName.isEmpty {
            return draftName
        }
        return "Você"
    }
    
    private func memberItem(name: String, face: Face) -> some View {
        VStack(spacing: 8) {
            Image(face.assetName)
                .resizable()
                .scaledToFit()
                .frame(width: 49, height: 49)
                .accessibilityHidden(true)

            Text(name)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(width: 72)
    }

    /// The members list, the invite button and the finish button.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Adicione Membros")
                    .font(.custom("Grandstander-ExtraBold", size: 30))
                    .foregroundStyle(.primary)

                Text("Convide as pessoas que moram com você")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 12) {
                        memberItem(name: resolvedName, face: creatorFace)

                        ForEach(otherResidents) { resident in
                            memberItem(name: resident.name, face: resident.face)
                        }

                        ZStack {
                            ButtonAddMembers {
                                Task {
                                    await inviteMember()
                                }
                            }
                            .disabled(isPreparingInvite)
                            .opacity(isPreparingInvite ? 0.5 : 1)

                            if isPreparingInvite {
                                ProgressView()
                                    .tint(Color("AccentColor"))
                                    .offset(y: -11)
                            }
                        }
                        .frame(width: 72)
                    }
                .padding(.top, 40)
            }
            
            if let membersLoadError {
                Text(membersLoadError)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            ComponentButton(textButton: "Registrar tarefas") {
                onFinish()
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 20)
        .background(Color("appBg"))
        .sheet(isPresented: Binding(
            get: { shareToPresent != nil },
            set: { if !$0 { shareToPresent = nil } }
        )) {
            if let share = shareToPresent {
                HouseholdSharingView(share: share)
            }
        }
        .alert("Não foi possível gerar o convite", isPresented: Binding(
            get: { inviteError != nil },
            set: { if !$0 { inviteError = nil } }
        )) {
            Button("OK", role: .cancel) { inviteError = nil }
        } message: {
            Text(inviteError ?? "")
        }
        .task(id: membersRefreshID) {
            guard scenePhase == .active else { return }

            while !Task.isCancelled {
                do {
                    let profiles = try await loadOtherResidents()
                    try Task.checkCancellation()

                    otherResidents = profiles
                    membersLoadError = nil
                } catch {
                    guard !Task.isCancelled else { return }

                    membersLoadError = "Falha ao carregar os moradores: \(error.leafMessage)"
                }

                do {
                    try await Task.sleep(for: .seconds(15))
                } catch {
                    return
                }
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .householdDatabaseDidChange)
        ) { _ in
            if scenePhase == .active {
                membersRefreshID = UUID()
            }
        }
        .onChange(of: scenePhase) { _, _ in
            membersRefreshID = UUID()
        }
    }
    /// Prepares the household share and presents it, or shows an alert if it fails.
    private func inviteMember() async {
        guard !isPreparingInvite else { return }
        isPreparingInvite = true
        defer { isPreparingInvite = false }

        do {
            shareToPresent = try await repository.prepareHouseholdShare()
        } catch {
            inviteError = error.leafMessage
        }
    }
}

#Preview {
    AddMembersView(
        repository: CloudKitTaskRepository(),
        creatorName: "Isabella",
        creatorFace: .avatar1,
        loadOtherResidents: { [] },
        onFinish: {},
    )
}
