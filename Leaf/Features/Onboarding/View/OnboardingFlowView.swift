//
//  OnBoardingFlowView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import Foundation
import SwiftUI

private enum OnboardingRoute: Hashable {
    case onboardingTwo
    case createProfile
    case addMembers
}

struct OnboardingFlowView: View {

    @State private var path: [OnboardingRoute] = []
    @State private var creatorName = ""
    @State private var creatorFace: Face = .avatar1

    private let draftStore: any OnboardingDraftStoring
    private let repository: any TaskRepositoryProtocol
    let onFinish: () -> Void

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
