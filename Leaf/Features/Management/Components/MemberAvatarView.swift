//
//  MemberAvatarView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI

/// A member's avatar with the name below it.
///
/// In the removal mode a red minus marker appears on the avatar; tapping the
/// avatar asks to remove that member. Outside the removal mode the avatar is
/// plain content, not a button, so it keeps its full color instead of looking disabled.
/// The current user's avatar is the exception: it is a button that edits the profile.
struct MemberAvatarView: View {
    /// The name shown below the avatar.
    let name: String
    /// The avatar asset name.
    let avatar: String
    /// Whether the red removal marker is shown. The avatar can be tapped only when it is.
    let showsRemovalMarker: Bool
    /// Whether the member is being removed. Dims the avatar and shows a progress indicator.
    let isRemoving: Bool
    /// Called when the user taps the avatar to remove the member.
    let onRemove: () -> Void
    /// Called when the user taps the avatar outside the removal mode.
    /// Pass `nil` for an avatar that is only content. Used to edit "Você".
    var onSelect: (() -> Void)? = nil

    /// The avatar and the name, as a button when it can be tapped.
    var body: some View {
        if showsRemovalMarker {
            // A disabled Button is dimmed by the system, so the avatar is a Button
            // only when it can actually be tapped. While removing, taps are ignored.
            Button(action: onRemove) {
                content
            }
            .buttonStyle(.plain)
            .allowsHitTesting(!isRemoving)
            .accessibilityLabel(name)
            .accessibilityHint("Remover membro")
        } else if let onSelect {
            Button(action: onSelect) {
                content
            }
            .buttonStyle(.plain)
            .accessibilityLabel(name)
            .accessibilityHint("Editar perfil")
        } else {
            content
                .accessibilityElement(children: .combine)
        }
    }

    private var content: some View {
        VStack(spacing: 6) {
            avatarImage
                .overlay(alignment: .topTrailing) {
                    if showsRemovalMarker {
                        removalMarker
                    }
                }

            Text(name)
                .font(AppFont.footnote)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .frame(width: 64)
        }
    }

    private var avatarImage: some View {
        Image(avatar)
            .resizable()
            .scaledToFit()
            .frame(width: 64, height: 64)
            .clipShape(.circle)
            .opacity(isRemoving ? 0.4 : 1)
            .overlay {
                if isRemoving {
                    ProgressView()
                }
            }
    }

    private var removalMarker: some View {
        Image(systemName: "minus.circle.fill")
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, .red)
            .font(.system(size: 22))
            .offset(x: 4, y: -4)
    }
}

// MARK: - Previews

#Preview("Estados do avatar") {
    VStack(alignment: .leading, spacing: 24) {
        previewRow(
            title: "Normal (deve ter a cor cheia)",
            showsRemovalMarker: false,
            isRemoving: false
        )
        previewRow(
            title: "Modo de remoção",
            showsRemovalMarker: true,
            isRemoving: false
        )
        previewRow(
            title: "Removendo",
            showsRemovalMarker: true,
            isRemoving: true
        )
    }
    .padding()
}

#Preview("Estados do avatar (escuro)") {
    VStack(alignment: .leading, spacing: 24) {
        previewRow(
            title: "Normal",
            showsRemovalMarker: false,
            isRemoving: false
        )
        previewRow(
            title: "Modo de remoção",
            showsRemovalMarker: true,
            isRemoving: false
        )
    }
    .padding()
    .preferredColorScheme(.dark)
}

private func previewRow(
    title: String,
    showsRemovalMarker: Bool,
    isRemoving: Bool
) -> some View {
    VStack(alignment: .leading, spacing: 8) {
        Text(title)
            .font(.caption)
            .foregroundStyle(.secondary)

        HStack(spacing: 16) {
            MemberAvatarView(
                name: "Ana",
                avatar: "Avatar1",
                showsRemovalMarker: showsRemovalMarker,
                isRemoving: isRemoving,
                onRemove: {}
            )
            MemberAvatarView(
                name: "Bruno",
                avatar: "Avatar2",
                showsRemovalMarker: showsRemovalMarker,
                isRemoving: false,
                onRemove: {}
            )
            MemberAvatarView(
                name: "Carla",
                avatar: "Avatar3",
                showsRemovalMarker: showsRemovalMarker,
                isRemoving: false,
                onRemove: {}
            )
        }
    }
}
