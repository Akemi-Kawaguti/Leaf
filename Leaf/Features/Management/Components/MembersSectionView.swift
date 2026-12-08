//
//  MembersSectionView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI

/// "Membros": the household avatars and, for the administrator, the "…" menu.
struct MembersSectionView: View {
    let viewModel: MembersViewModel
    let onAddMembers: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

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

    private var menu: some View {
        Menu {
            Button("Adicionar membros", systemImage: "plus", action: onAddMembers)

            Button("Remover membros", systemImage: "trash", role: .destructive) {
                viewModel.startRemovalMode()
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.title2)
                .accessibilityLabel("Opções de membros")
        }
    }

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
