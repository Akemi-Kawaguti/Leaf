//
//  ProfilePhoto.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

struct ProfilePhoto: View {
    @Environment(\.colorScheme) private var colorScheme

    var imageName: String = "Avatar1"
    var size: CGFloat = 120

    private var AvatarBackground: Color {
        colorScheme == .dark ? Color.gray.opacity(0.35) : Color.gray.opacity(0.15)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(AvatarBackground)

            Image(imageName)
                .resizable()
                .scaledToFit()
                .padding(size * 0.2)
        }
        .frame(width: size, height: size)
    }
}

#Preview {
    ProfilePhoto()
}
