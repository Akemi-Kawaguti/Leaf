//
//  ProfilePhoto.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

<<<<<<< Updated upstream
=======
import SwiftUI

struct ProfilePhoto: View {
    @Environment(\.colorScheme) private var colorScheme

    var imageName: String = "Avatar1"

    private var avatarBackground: Color {
        colorScheme == .dark ? Color.gray.opacity(0.35) : Color.gray.opacity(0.15)
    }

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
>>>>>>> Stashed changes
