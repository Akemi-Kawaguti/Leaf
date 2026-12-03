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
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .glassEffect(
                    .regular.tint(Color("AccentColor")),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .frame(width: 298, height: 40)
    }
}

#Preview {
    ComponentButton(textButton: "Criar perfil") {}
}
