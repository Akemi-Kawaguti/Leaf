//
//  AddMembersView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import CloudKit
import SwiftUI

struct AddMembersView: View {

    let repository: any TaskRepositoryProtocol
    let creatorName: String
    let creatorFace: Face
    let onFinish: () -> Void

    @State private var shareToPresent: CKShare?
    @State private var isPreparingInvite = false
    @State private var inviteError: String?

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

            HStack(alignment: .bottom, spacing: 30) {
                VStack(spacing: 8) {
                    Circle()
                        .fill(.clear)
                        .frame(width: 64, height: 64)
                        .overlay {
                            Image(creatorFace.assetName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 64, height: 64)
                        }

                    Text(creatorName.isEmpty ? "Você" : creatorName)
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
                .frame(width: 72)

                ButtonAddMembers {
                    Task {
                        await inviteMember()
                    }
                }
                .frame(width: 72)
                .disabled(isPreparingInvite)
                .opacity(isPreparingInvite ? 0.5 : 1.0)
            }
            .padding(.top, 45)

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
    }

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
        onFinish: {}
    )
}


//
