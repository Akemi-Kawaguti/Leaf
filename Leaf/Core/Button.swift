//
//  Button.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//
import SwiftUI

struct ComponentButton: View {
    var textButton: String = "Continuar"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(textButton)
                .font(.headline)
                .fontWeight(.medium)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
        }
        .buttonStyle(.glassProminent)
        .tint(Color("AccentColor"))
    }
}

#Preview {
    ComponentButton(textButton: "Criar perfil") {
        print("Criar perfil")
    }
    .padding()
}
