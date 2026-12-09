//
//  CreateProfileView.swift
//  Leaf
//
//  Created by Isabella Avelina on 06/12/26.
//

import SwiftUI


struct CreateProfileView: View {

    let continueTitle: String

    let onAddMembers: (_ name: String, _ face: Face) -> Void
    private let draftStore: any OnboardingDraftStoring
    private let maxNameLength = 10

    @AppStorage("userProfileName") private var savedName = ""
    @AppStorage("userProfileAvatar") private var savedAvatar = Face.avatar1.rawValue

    @State private var selectedFace: Face = .avatar1
    @State private var name = ""

   
    init(
        draftStore: any OnboardingDraftStoring = UserDefaultsOnboardingDraftStore(),
        continueTitle: String = "Adicionar membros",
        onAddMembers: @escaping (_ name: String, _ face: Face) -> Void
    ) {
        self.draftStore = draftStore
        self.continueTitle = continueTitle
        self.onAddMembers = onAddMembers
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {

                ProfilePhoto(imageName: selectedFace.assetName)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)

                VStack(alignment: .leading, spacing: 20) {

                    Text("Escolha uma Leafmoji")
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
                    .onChange(of: name) { _, newValue in
                        if newValue.count > maxNameLength {
                            name = String(newValue.prefix(maxNameLength))
                        }
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color("appBg"))
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Faça seu perfil")
                    .font(.custom("Grandstander-ExtraBold", size: 30))
                    .foregroundStyle(.primary)

                Text("Escolha um nome e uma Leafmoji para você.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 12)
            .background(Color("appBg"))
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ComponentButton(
                textButton: continueTitle
            ) {
                saveProfileAndContinue()
            }
            .disabled(trimmedName.isEmpty)
            .opacity(trimmedName.isEmpty ? 0.5 : 1.0)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 20)
            .background(Color("appBg"))
        }
        .onAppear {
            loadInitialProfile()
        }
    }

    /// Fills the form from the draft, or from `AppStorage` when the draft has no value.
    private func loadInitialProfile() {
        if let draft = draftStore.load() {
            if !draft.profileName.isEmpty {
                name = String(draft.profileName.prefix(maxNameLength))
            } else if !savedName.isEmpty {
                name = String(savedName.prefix(maxNameLength))
            }

            if draft.resident.avatar != nil {
                selectedFace = draft.profileFace
            } else if let existingFace = Face(rawValue: savedAvatar) {
                selectedFace = existingFace
            }
        } else {
            if !savedName.isEmpty {
                name = String(savedName.prefix(maxNameLength))
            }
            if let existingFace = Face(rawValue: savedAvatar) {
                selectedFace = existingFace
            }
        }
    }

    private func saveProfileAndContinue() {
        let finalName = String(trimmedName.prefix(maxNameLength))
        guard !finalName.isEmpty else { return }

        savedName = finalName
        savedAvatar = selectedFace.rawValue

        var draft = draftStore.load() ?? OnboardingDraft()
        draft.profileName = finalName
        draft.profileFace = selectedFace

        let color = draft.resident.color?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if color.isEmpty {
            draft.resident.color = "postItBlue"
        }

        draftStore.save(draft)
        onAddMembers(finalName, selectedFace)
    }
}

#Preview {
    CreateProfileView { _, _ in }
}
