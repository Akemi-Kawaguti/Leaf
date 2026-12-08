//
//  Onboarding2.swift
//  Leaf
//
//  Created by Sarah Freitas on 08/12/26.
//

import SwiftUI

struct Onboarding2: View {
    
    let onCreateProfile: () -> Void
    
    @State private var trigger = false
    
    var body: some View {
        
        VStack {
            
            Spacer()
            
            Text("Crie Tarefas")
                .font(AppFont.largeTitle)
                .multilineTextAlignment(.center)
                .padding(.top)
            
            NavigationStack {
                
                VStack(spacing: 24) {
                    
                    Spacer()
                    
                    OnBoardingView(trigger: $trigger) {
                        OnBoardingItem(symbol: "suit.heart.fill", background: Color("postItPink"))
                        OnBoardingItem(symbol: "bed.double", background: Color("postItBlue"))
                        OnBoardingItem(symbol: "figure.walk", background: Color("postItYellow"))
                        OnBoardingItem(symbol: "brain.head.profile", background: Color("postItGreen"))
                        OnBoardingItem(symbol: "ear", background: Color("AccentColor"))
                        OnBoardingItem(symbol: "figure", background: Color("postItPurple"))
                        OnBoardingItem(symbol: "apple.logo", background: Color("postItOrange"))
                    }

                    Button("Trigger Effect") {
                        trigger.toggle()
                    }
                    .buttonStyle(.borderedProminent)
                    
                    Spacer()
                    
                    Text("Atribua \(Text("responsáveis").foregroundStyle(.accent).bold()) e\ne organize as demandas")
                        .font(AppFont.title2)
                        .multilineTextAlignment(.center)
                    
                    Spacer()
                    
                    ComponentButton(textButton: "O que o app faz?") {
                        onCreateProfile()
                    }
                }
            }
        }
        .padding()
    }
}

#Preview {
    Onboarding2(onCreateProfile: {})
}
