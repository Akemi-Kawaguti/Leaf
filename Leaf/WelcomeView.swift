//
//  ContentView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI
import CoreData

/// The first onboarding screen, which welcomes the user to Leaf.
///
/// Shows the app mascot and slogan, and a button that moves to the next
/// onboarding step.
struct WelcomeView: View {
    
    /// Called when the user taps the button to continue to the next onboarding step.
    let onOnboarding2: () -> Void
    
    var body: some View {
        
        VStack {
            Spacer()
            
            Text("Bem vindo(a)\nao Leaf")
                .font(AppFont.largeTitle)
                .multilineTextAlignment(.center)
            
            Spacer()
            
            Image ("AntLeaf")
            
            Spacer()
            
            Text("Dividir \(Text("tarefas").foregroundStyle(.accent).bold()) as\ntorna mais leves!")
                .font(AppFont.title2)
                .multilineTextAlignment(.center)
            
            Spacer()
            
            ComponentButton(textButton: "O que o app faz?") {
                onOnboarding2()
            }
        }
        .padding()
    }
}

#Preview {
    WelcomeView(onOnboarding2: {})
}
