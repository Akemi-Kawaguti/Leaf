//
//  ResultsOnboardingIntro.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import SwiftUI

/// The introduction of the results, the second onboarding step.
struct ResultsOnboardingIntro: View {
    
    /// Called when the user continues.
    let onResults: () -> Void
    
    /// The text and the continue button.
    var body: some View {
        ZStack {
            Color.appBg
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()

                Text("Visualize seu resultado")
                    .font(AppFont.largeTitle)

                Spacer()

                Image("ChartImage")
                    .resizable()
                    .scaledToFit()
                    .accessibilityHidden(true)

                Spacer()

                Text("Veja as tarefas concluídas e quais ainda precisam ser feitas.")
                    .font(AppFont.title2)

                Spacer()

                ComponentButton(textButton: "Comece a usar") {
                    onResults()
                }
            }
            .multilineTextAlignment(.center)
            .padding()
        }
    }
}

#Preview {
    ResultsOnboardingIntro(onResults: {})
}
