//
//  AddMembersView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import CloudKit
import SwiftUI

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

    /// The avatar to show: ``creatorFace`` when it is not the default, otherwise the draft avatar.
    private var resolvedFace: Face {
        if creatorFace != .avatar1 {
            return creatorFace
        }
        return draftStore.load()?.profileFace ?? creatorFace
    }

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
                HStack(alignment: .bottom, spacing: 30) {
                    ForEach(otherResidents) { resident in
                        VStack(spacing: 8) {
                            Image(resident.face.assetName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 64, height: 64)
                            
                            Text(resident.name)
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                                .lineLimit(1)
                        }
                        .frame(width: 72)
                    }
                    
                    ZStack {
                        ButtonAddMembers {
                            Task {
                                await inviteMember()
                            }
                        }
                        .disabled(isPreparingInvite)
                        .opacity(isPreparingInvite ? 0.5 : 1.0)
                        
                        if isPreparingInvite {
                            ProgressView()
                                .tint(Color("AccentColor"))
                                .offset(y: -11)
                        }
                    }
                    .frame(width: 72)
                }
                .padding(.top, 45)
            }
            
            if let membersLoadError {
                Text(membersLoadError)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button("Atualizar membros") {
                membersRefreshID = UUID()
            }
            .font(.footnote)
            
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
            do {
                let profiles = try await loadOtherResidents()
                try Task.checkCancellation()

                otherResidents = profiles
                membersLoadError = nil
            } catch {
                guard !Task.isCancelled else { return }
                membersLoadError = "Falha ao carregar os moradores: \(error.localizedDescription)"
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .householdDatabaseDidChange)
        ) { _ in
            membersRefreshID = UUID()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                membersRefreshID = UUID()
            }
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
            inviteError = error.localizedDescription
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
