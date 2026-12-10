//
//  ProfilePhoto.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI

/// A large preview of the chosen avatar on a circular background.
struct ProfilePhoto: View {
    @Environment(\.colorScheme) private var colorScheme

    /// The name of the avatar image asset.
    var imageName: String = "Avatar1"

    private var avatarBackground: Color {
        colorScheme == .dark ? Color.gray.opacity(0.35) : Color.gray.opacity(0.15)
    }

    /// The avatar on a circle.
    var body: some View {
        ZStack {
            Circle()
                .fill(avatarBackground)
                .frame(width: 280, height: 280)

            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(width: 200, height: 200)
        }
    }
}

#Preview {
    ProfilePhoto()
}
