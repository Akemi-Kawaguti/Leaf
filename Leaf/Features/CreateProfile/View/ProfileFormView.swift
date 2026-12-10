//
//  ProfileFormView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 10/12/26.
//

import SwiftUI

/// The profile form: title, avatar preview, avatar options, name field and button.
///
/// Shared by ``CreateProfileView`` (onboarding) and ``EditProfileView`` (edit
/// the profile later), so both screens look the same. It only shows the values
/// it receives; saving is up to the screen that uses it.
struct ProfileFormView: View {

    /// The large title.
    let title: String
    /// The line below the title.
    let subtitle: String
    /// The title of the button at the bottom.
    let buttonTitle: String
    /// Disables the button, for example while the profile is being saved.
    var isBusy = false
    /// The name being typed.
    @Binding var name: String
    /// The chosen avatar.
    @Binding var face: Face
    /// Called when the user taps the button with a non-empty name.
    let onSubmit: () -> Void

    /// The typed name without surrounding whitespace.
    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSubmitDisabled: Bool {
        trimmedName.isEmpty || isBusy
    }

    /// The title, the avatar, the name field and the button.
    var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            VStack(alignment: .leading, spacing: 8) {

                Text(title)
                    .font(.custom("Grandstander-ExtraBold", size: 30))
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 12)
            .background(Color("appBg"))
            .zIndex(1)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    ProfilePhoto(imageName: face.assetName)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)

                    VStack(alignment: .leading, spacing: 20) {

                        Text("Escolha um Leafmoji")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.primary)

                        FaceOptions(selectedFace: $face)
                    }
                    .padding(.top, 38)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Nome")
                            .font(.custom("RedondPro-Bold", size: 16))
                            .foregroundStyle(.primary)

                        TextField(
                            "",
                            text: $name,
                            prompt: Text("Seu nome")
                                .font(.custom("RedondPro-Regular", size: 15))
                                .foregroundStyle(Color.gray.opacity(0.6))
                        )
                        .font(.custom("RedondPro-Regular", size: 15))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                        .background(Color("BgLabel"))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 20)
                }
            }
            .clipped()
            .scrollDismissesKeyboard(.interactively)

            ComponentButton(textButton: buttonTitle) {
                guard !trimmedName.isEmpty else { return }
                onSubmit()
            }
            .disabled(isSubmitDisabled)
            .opacity(isSubmitDisabled ? 0.5 : 1.0)
            .frame(maxWidth: .infinity)
            .padding(.top, 12)
            .background(Color("appBg"))
            .zIndex(1)

        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 20)
        .background(Color("appBg"))
    }
}

#Preview {
    @Previewable @State var name = "Mirella"
    @Previewable @State var face = Face.avatar3

    ProfileFormView(
        title: "Edite o seu perfil",
        subtitle: "Escolha um nome e um Leafmoji para você.",
        buttonTitle: "Salvar",
        name: $name,
        face: $face,
        onSubmit: {}
    )
}
