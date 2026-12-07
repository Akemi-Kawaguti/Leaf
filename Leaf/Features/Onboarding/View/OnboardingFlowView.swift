//
//  OnBoardingFlowView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import Foundation
import SwiftUI

private enum OnboardingRoute: Hashable {
    case createProfile
    case addMembers
}

struct OnboardingFlowView: View {
    
    @State private var path: [OnboardingRoute] = []
    private let repository = CloudKitTaskRepository()
    
    var body: some View {
        NavigationStack(path: $path) {
            WelcomeView(onCreateProfile: { path.append(.createProfile) })
                .navigationDestination(for: OnboardingRoute.self) { route in
                    switch route {
                    case .createProfile:
                        CreateProfileView(onAddMembers: { path.append(.addMembers) })
                    case .addMembers:
                        AddMembersView(repository: repository)
                    }
                }
        }
    }
}

#Preview {
    OnboardingFlowView()
}
