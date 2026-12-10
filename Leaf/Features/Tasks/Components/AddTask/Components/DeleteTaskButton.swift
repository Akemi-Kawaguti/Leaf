//
//  DeleteTaskButton.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import SwiftUI

/// A full-width red button with a glass effect, for destructive actions.
struct DestructiveButton: View {

    /// The button title.
    let text: String
    /// Called when the user taps the button.
    let action: () -> Void

    /// The delete button and its confirmation.
    var body: some View {
        SwiftUI.Button(role: .destructive, action: action) {
            Text(text)
                .font(.headline)
                .fontWeight(.medium)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .clipShape(
                    RoundedRectangle(cornerRadius: 20)
                )
        }
        .buttonStyle(.glass)
        .foregroundStyle(.red)
    }
}

#Preview {
    VStack(spacing: 20) {
        DestructiveButton(
            text: "Deletar Tarefa",
            action: {}
        )
    }
    .padding()
}
