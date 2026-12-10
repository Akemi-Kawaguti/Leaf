//
//  ButtonAddMembers.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI
/// A circular plus button with a title below it, used to invite members.
struct ButtonAddMembers: View {
    /// The title shown below the button.
    var title: String = "Adicionar"
    /// Called when the user taps the button.
    let action: () -> Void

    /// The button to add members.
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Circle()
                    .fill(Color("bottomColor"))
                    .frame(width: 49, height: 49)
                    .overlay {
                        Image(systemName: "plus")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(Color("AccentColor"))
                    }

                Text(title)
                    .font(.system(size: 13, weight: .heavy, design: .rounded))           .foregroundStyle(.primary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ButtonAddMembers(action: {})
        .padding()
}


//
