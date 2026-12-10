//
//  ContentView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

/// The welcome screen that leads to onboarding.
struct WelcomeView: View {
    
    /// Called when the user taps the button to start onboarding.
    let onOnboarding2: () -> Void
    
    /// The welcome text and the start button.
    var body: some View {
        ZStack {
            Color.appBg
                .ignoresSafeArea()
            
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
}

#Preview {
    WelcomeView(onOnboarding2: {})
}
