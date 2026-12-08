//
//  CreateProfileView.swift
//  Leaf
//
//  Created by Isabella Avelina on 06/12/26.
//

import SwiftUI

/// The onboarding screen where the user chooses a name and an avatar.
///
/// The profile is saved in the onboarding draft and in `AppStorage`. When the
/// screen appears, it restores a profile typed earlier.
struct CreateProfileView: View {
    
    let continueTitle: String

    /// Called with the trimmed name and the chosen avatar when the user continues.
    let onAddMembers: (_ name: String, _ face: Face) -> Void
    private let draftStore: any OnboardingDraftStoring
    
    /// The last profile name saved on this device.
    @AppStorage("userProfileName") private var savedName = ""
    /// The raw value of the last avatar saved on this device.
    @AppStorage("userProfileAvatar") private var savedAvatar = Face.avatar1.rawValue

    @State private var selectedFace: Face = .avatar1
    @State private var name = ""

    /// Creates the profile screen.
    ///
    /// - Parameters:
    ///   - draftStore: Where the profile is kept until the household exists.
    ///   - onAddMembers: Called when the user continues to the next step.
    init(
        draftStore: any OnboardingDraftStoring = UserDefaultsOnboardingDraftStore(),
        continueTitle: String = "Adicionar membros",
        onAddMembers: @escaping (_ name: String, _ face: Face) -> Void
    ) {
        self.draftStore = draftStore
        self.continueTitle = continueTitle
        self.onAddMembers = onAddMembers
    }

    /// The typed name without surrounding whitespace. The button is disabled while it is empty.
    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            VStack(alignment: .leading, spacing: 8) {

                Text("Faça seu perfil")
                    .font(.custom("Grandstander-ExtraBold", size: 30))
                    .foregroundStyle(.primary)

                Text("Escolha um nome e uma carinha para você.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 12)
            .background(Color("appBg"))
            .zIndex(1)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    ProfilePhoto(imageName: selectedFace.assetName)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)

                    VStack(alignment: .leading, spacing: 20) {

                        Text("Escolha uma carinha")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.primary)

                        FaceOptions(selectedFace: $selectedFace)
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

            ComponentButton(
                textButton: continueTitle
            ) {
                saveProfileAndContinue()
            }
            .disabled(trimmedName.isEmpty)
            .opacity(trimmedName.isEmpty ? 0.5 : 1.0)
            .frame(maxWidth: .infinity)
            .padding(.top, 12)
            .background(Color("appBg"))
            .zIndex(1)

        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 20)
        .background(Color("appBg"))
        .onAppear {
            loadInitialProfile()
        }
    }

    /// Fills the form from the draft, or from `AppStorage` when the draft has no value.
    private func loadInitialProfile() {
        if let draft = draftStore.load() {
            if !draft.profileName.isEmpty {
                name = draft.profileName
            } else if !savedName.isEmpty {
                name = savedName
            }

            if draft.resident.avatar != nil {
                selectedFace = draft.profileFace
            } else if let existingFace = Face(rawValue: savedAvatar) {
                selectedFace = existingFace
            }
        } else {
            if !savedName.isEmpty {
                name = savedName
            }
            if let existingFace = Face(rawValue: savedAvatar) {
                selectedFace = existingFace
            }
        }
    }

    /// Saves the profile and calls ``onAddMembers``.
    private func saveProfileAndContinue() {
        guard !trimmedName.isEmpty else { return }

        savedName = trimmedName
        savedAvatar = selectedFace.rawValue

        var draft = draftStore.load() ?? OnboardingDraft()
        draft.profileName = trimmedName
        draft.profileFace = selectedFace

        let color = draft.resident.color?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if color.isEmpty {
            draft.resident.color = "postItBlue"
        }

        draftStore.save(draft)
        onAddMembers(trimmedName, selectedFace)
    }
}

#Preview {
    CreateProfileView { _, _ in }
}
