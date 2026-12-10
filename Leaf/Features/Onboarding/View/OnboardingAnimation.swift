//
//  Onboarding2.swift
//  Leaf
//
//  Created by Sarah Freitas on 08/12/26.
//

import SwiftUI

/// The second onboarding screen, which presents task creation with a looping animation.
struct OnboardingAnimation: View {
    
    /// Called when the user taps the button to continue to profile creation.
    let onCreateProfile: () -> Void
    
    /// Toggled to replay the animation, every 7.2 seconds while the screen is visible.
    @State private var trigger = false
    
    /// The animated post-its.
    var body: some View {
        ZStack {
            Color.appBg
                .ignoresSafeArea()
            
            VStack {
                
                Spacer()
                
                Text("Crie Tarefas")
                    .font(AppFont.largeTitle)
                    .multilineTextAlignment(.center)
                    .padding(.top)
                
                VStack(spacing: 24) {
                    
                    Spacer()
                    
                    OnBoardingView(trigger: $trigger) {
                        OnBoardingItem(symbol: "Pet", background: Color("postItPink"))
                        OnBoardingItem(symbol: "Cleaning", background: Color("postItBlue"))
                        OnBoardingItem(symbol: "Dishes", background: Color("postItYellow"))
                        OnBoardingItem(symbol: "Plants", background: Color("postItGreen"))
                        OnBoardingItem(symbol: "Market", background: Color("AccentColor"))
                        OnBoardingItem(symbol: "Pet", background: Color("postItPurple"))
                        OnBoardingItem(symbol: "Cooking", background: Color("postItOrange"))
                    }
                    
                    Spacer()
                    
                    Text("Atribua \(Text("responsáveis").foregroundStyle(.accent).bold()) e\ne organize as demandas")
                        .font(AppFont.title2)
                        .multilineTextAlignment(.center)
                    
                    Spacer()
                    
                    ComponentButton(textButton: "Continuar") {
                        onCreateProfile()
                    }
                }
                .padding()
                .task {
                    try? await Task.sleep(for: .milliseconds(150))
                    trigger.toggle()
                    
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(7.2))
                        trigger.toggle()
                    }
                }
            }
        }
    }
}
#Preview {
    OnboardingAnimation(onCreateProfile: {})
}
