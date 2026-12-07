//
//  DeleteTaskButton.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import SwiftUI

struct DestructiveButton: View {

    let text: String
    let action: () -> Void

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
