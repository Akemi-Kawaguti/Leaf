//
//  EditProfileView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 10/12/26.
//

import SwiftUI

/// The screen where a resident changes their name and avatar.
///
/// Opened from the "Editar perfil" menu item or by tapping "Você" on the
/// management screen. It reuses ``ProfileFormView``, the same form as the
/// onboarding profile screen.
///
/// Saving writes the resident record in the household zone, so every member
/// sees the new name and avatar. The post-it color follows the avatar.
struct EditProfileView: View {

    /// The members view model that saves the profile.
    let members: MembersViewModel

    @Environment(\.dismiss) private var dismiss

    /// The last profile name saved on this device (also used by onboarding).
    @AppStorage("userProfileName") private var savedName = ""
    /// The raw value of the last avatar saved on this device.
    @AppStorage("userProfileAvatar") private var savedAvatar = Face.avatar1.rawValue

    @State private var name: String
    @State private var face: Face
    @State private var errorMessage: String?

    /// Creates the screen filled with the current profile.
    init(members: MembersViewModel) {
        self.members = members
        _name = State(initialValue: members.currentResident.name)
        _face = State(initialValue: members.currentResident.face)
    }

    /// The profile form with a cancel button and an error alert.
    var body: some View {
        NavigationStack {
            ProfileFormView(
                title: "Edite o seu perfil",
                subtitle: "Escolha um nome e um Leafmoji para você.",
                buttonTitle: "Salvar",
                isBusy: members.isSavingProfile,
                name: $name,
                face: $face,
                onSubmit: save
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                    .disabled(members.isSavingProfile)
                }
            }
            .alert(
                "Não foi possível salvar o perfil",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .interactiveDismissDisabled(members.isSavingProfile)
    }

    /// Saves the profile, tells the other screens and closes.
    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let current = members.currentResident

        // Nothing changed: no need to write to CloudKit.
        guard trimmedName != current.name || face != current.face else {
            dismiss()
            return
        }

        Task {
            do {
                try await members.updateProfile(name: trimmedName, face: face)

                savedName = trimmedName
                savedAvatar = face.rawValue

                // Home and Tasks reload the residents when this is posted.
                NotificationCenter.default.post(name: .householdDatabaseDidChange, object: nil)
                dismiss()
            } catch is CancellationError {
                return
            } catch {
                errorMessage = error.leafMessage
            }
        }
    }
}
