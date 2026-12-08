//
//  Onboarding2.swift
//  Leaf
//
//  Created by Sarah Freitas on 08/12/26.
//

import SwiftUI

struct OnboardingAnimation: View {
    
    let onCreateProfile: () -> Void
    
    @State private var trigger = false
    
    var body: some View {
        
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
#Preview {
    OnboardingAnimation(onCreateProfile: {})
}
