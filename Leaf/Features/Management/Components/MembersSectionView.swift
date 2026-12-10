//
//  MembersSectionView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI

/// "Membros": the household avatars and, for the administrator, the "…" menu.
struct MembersSectionView: View {
    /// The members and the removal mode.
    let viewModel: MembersViewModel
    /// Called when the administrator chooses to add members.
    let onAddMembers: () -> Void
    
    @State private var showsDeleteConfirmation = false
    @State private var deleteError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            
            if let error = viewModel.loadError {
                Text("Não foi possível carregar os moradores: \(error.leafMessage)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if viewModel.isRemovalModeActive {
                removalBanner
            }

            ScrollView(.horizontal) {
                HStack(spacing: 16) {
                    ForEach(viewModel.members) { member in
                        MemberAvatarView(
                            name: viewModel.displayName(for: member),
                            avatar: member.avatar,
                            showsRemovalMarker: viewModel.isRemovalModeActive
                                && viewModel.canRemove(member),
                            isRemoving: viewModel.removingMemberID == member.id,
                            onRemove: { viewModel.requestRemoval(of: member) }
                        )
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
        .disabled(viewModel.isDeletingHousehold)
        .confirmationDialog(
            "Excluir esta casa?",
            isPresented: $showsDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Excluir casa para todos", role: .destructive) {
                Task {
                    do {
                        try await viewModel.deleteHousehold()
                        NotificationCenter.default.post(
                            name: .householdWasDeleted,
                            object: nil
                        )
                    } catch is CancellationError {
                        return
                    } catch {
                        deleteError = error.leafMessage
                    }
                }
            }

            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Todos os moradores perderão o acesso. As tarefas, o histórico e os perfis desta casa serão apagados permanentemente.")
        }
        .alert(
            "Não foi possível excluir a casa",
            isPresented: Binding(
                get: { deleteError != nil },
                set: { if !$0 { deleteError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "")
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Membros")
                    .font(AppFont.title2Emphasized)
                Text("Quem mora na sua residência atual.")
                    .font(AppFont.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if viewModel.canManageMembers {
                menu
            }
        }
    }
    
    /// The administrator's menu, with options to add and remove members.
    private var menu: some View {
        Menu {
            Button("Adicionar membros", systemImage: "plus", action: onAddMembers)

            Button("Remover membros", systemImage: "trash", role: .destructive) {
                viewModel.startRemovalMode()
            }
            
            Divider()

            Button("Excluir casa", systemImage: "house.slash", role: .destructive) {
                showsDeleteConfirmation = true
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.title2)
                .accessibilityLabel("Opções de membros")
        }
        .frame(width: 44, height: 44)
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive())
    }
    
    /// The hint shown during the removal mode, with a button to end it.
    private var removalBanner: some View {
        HStack {
            Text("Toque em um membro para removê-lo.")
                .font(AppFont.footnote)
                .foregroundStyle(.secondary)

            Spacer()

            Button("OK") {
                viewModel.finishRemovalMode()
            }
            .font(AppFont.footnote.weight(.bold))
        }
    }
}
