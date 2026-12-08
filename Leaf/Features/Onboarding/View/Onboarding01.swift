//
//  Onboarding01.swift
//  Leaf
//
//  Created by Sarah Freitas on 08/12/26.
//

import SwiftUI

struct Onboarding01: View {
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
            }
        }
        .padding()
    }
}

#Preview {
    Onboarding01()
}
