//
//  Button.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

/// The primary call-to-action button of Leaf: a full-width capsule with the accent color and a glass effect.
///
/// ```swift
/// ComponentButton(textButton: "Criar perfil") {
///     createProfile()
/// }
/// ``
struct ComponentButton: View {
    /// The button title. Defaults to "Continuar".
    var textButton: String = "Continuar"
    /// Called when the user taps the button.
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
