//
//  ContentView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI
import CoreData

struct WelcomeView: View {
    
    let onCreateProfile: () -> Void
    
    var body: some View {
        VStack {
            Text("Bem-vindo(a) ao Leaf ")
            
            ComponentButton(textButton: "Criar perfil") {
                onCreateProfile()
            }
        }
    }
}

#Preview {
    WelcomeView(onCreateProfile: {})
}
