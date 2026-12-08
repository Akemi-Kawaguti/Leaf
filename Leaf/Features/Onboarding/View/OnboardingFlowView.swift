//
//  OnBoardingFlowView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import Foundation
import SwiftUI

/// The screens pushed on the onboarding navigation stack, after ``WelcomeView``.
private enum OnboardingRoute: Hashable {
    /// The animation that presents the app. See ``OnboardingAnimation``.
    case onboardingTwo
    /// The profile screen. See ``CreateProfileView``.
    case createProfile
    /// The screen that invites members. See ``AddMembersView``.
    case addMembers
}

/// The onboarding navigation flow.
///
/// The flow goes through these screens:
/// 1. ``WelcomeView``
/// 2. ``OnboardingAnimation``, which shows what the app does.
/// 3. ``CreateProfileView``, where the user picks a name and an avatar.
/// 4. ``AddMembersView``, where the user can invite the people they live with.
///
/// The profile is kept in an ``OnboardingDraft`` until the household exists in CloudKit.
struct OnboardingFlowView: View {

    @State private var path: [OnboardingRoute] = []
    @State private var creatorName = ""
    @State private var creatorFace: Face = .avatar1

    private let draftStore: any OnboardingDraftStoring
    private let repository: any TaskRepositoryProtocol
    /// Called when the user finishes onboarding.
    let onFinish: () -> Void

    /// Creates the onboarding flow.
    ///
    /// - Parameters:
    ///   - draftStore: Where the profile typed during onboarding is kept.
    ///   - repository: The repository used to invite members.
    ///   - onFinish: Called when the user finishes onboarding.
    init(
        draftStore: any OnboardingDraftStoring = UserDefaultsOnboardingDraftStore(),
        repository: any TaskRepositoryProtocol = CloudKitTaskRepository(),
        onFinish: @escaping () -> Void
    ) {
        self.draftStore = draftStore
        self.repository = repository
        self.onFinish = onFinish
    }

    var body: some View {
        NavigationStack(path: $path) {
            WelcomeView(onOnboarding2: { path.append(.onboardingTwo) })
                .navigationDestination(for: OnboardingRoute.self) { route in
                    switch route {
                    case .onboardingTwo:
                        OnboardingAnimation(onCreateProfile: {
                            path.append(.createProfile)
                        })
                    case .createProfile:
                        CreateProfileView(draftStore: draftStore) { name, face in
                            handleProfileCreated(name: name, face: face)
                        }
                    case .addMembers:
                        AddMembersView(
                            repository: repository,
                            creatorName: creatorName,
                            creatorFace: creatorFace,
                            onFinish: onFinish
                        )
                    }
                }
        }
    }

    /// Saves the profile in the draft and moves to the screen that adds members.
    private func handleProfileCreated(name: String, face: Face) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        var draft = draftStore.load() ?? OnboardingDraft()
        draft.profileName = trimmedName
        draft.profileFace = face
        draftStore.save(draft)

        creatorName = trimmedName
        creatorFace = face
        path.append(.addMembers)
    }
}

#Preview {
    OnboardingFlowView(onFinish: {})
}
