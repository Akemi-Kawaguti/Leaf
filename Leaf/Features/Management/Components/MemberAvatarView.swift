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
/// avatar asks to remove that member.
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

    var body: some View {
        Button(action: onRemove) {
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
        .buttonStyle(.plain)
        .disabled(!showsRemovalMarker || isRemoving)
        .accessibilityLabel(name)
        .accessibilityHint(showsRemovalMarker ? "Remover membro" : "")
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
