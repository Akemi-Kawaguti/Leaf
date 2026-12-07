//
//  AppRootView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import SwiftUI

struct AppRootView: View {
    
    @AppStorage("hasFinishedOnboarding") private var hasFinishedOnboarding = false
    
    @State private var selectedTab: MainTab = .home
    
    var body: some View {
        if hasFinishedOnboarding {
            MainTabView(selectedTab: $selectedTab)
        } else {
            OnboardingFlowView(onFinish: {
                selectedTab = .tasks
                hasFinishedOnboarding = true
            })
        }
    }
}

#Preview {
    AppRootView()
}
