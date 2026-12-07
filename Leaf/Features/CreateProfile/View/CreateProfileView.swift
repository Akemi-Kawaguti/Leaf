//
//  CreateProfileView.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 06/12/26.
//

import SwiftUI

struct CreateProfileView: View {
    
    let onAddMembers: () -> Void

    @State private var selectedPage = 0
    @State private var name = ""

    var body: some View {

        VStack(alignment: .leading, spacing: 0) {
            
            VStack(alignment: .leading, spacing: 8) {
                
                Text("Faça seu perfil")
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(.primary)
                
                Text("Escolha um nome e uma carinha para você.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
            
            // MARK: - Profile Preview
            
            VStack {
                
                Circle()
                    .fill(Color("chartsSecondary"))
                    .overlay {
                        
                        Image(systemName: "face.smiling")
                            .font(.system(size: 85))
                            .foregroundStyle(.gray.opacity(0.5))
                    }
                    .frame(width: 240, height: 240)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 28)
            
            VStack(alignment: .leading, spacing: 20) {
                
                Text("Escolha uma carinha")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary)
                
                TabView(selection: $selectedPage) {
                    
                    ForEach(0..<3, id: \.self) { page in
                        
                        LazyVGrid(
                            columns: Array(
                                repeating: GridItem(.flexible()),
                                count: 5
                            ),
                            spacing: 20
                        ) {
                            
                            ForEach(0..<10, id: \.self) { index in
                                
                                Circle()
                                    .fill(Color("chartsSecondary"))
                                    .overlay {
                                        
                                        Image(systemName: "face.smiling")
                                            .foregroundStyle(.gray)
                                    }
                                    .frame(width: 48, height: 48)
                            }
                        }
                        .padding(.horizontal, 4)
                        .tag(page)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 116)
                
                // Page Indicator
                
                HStack(spacing: 5) {
                    
                    ForEach(0..<3, id: \.self) { page in
                        
                        Circle()
                            .fill(
                                selectedPage == page
                                ? Color("AccentColor")
                                : Color.gray.opacity(0.3)
                            )
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.top, 38)
            
            
            VStack(alignment: .leading, spacing: 10) {
                
                Text("Nome")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary)
                
                TextField("Seu nome", text: $name)
                    .padding(.horizontal, 16)
                    .frame(height: 52)
                    .background(Color("chartsSecondary"))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .padding(.top, 12)
            
            Spacer(minLength: 20)
            

            ComponentButton(
                textButton: "Adicionar membros"
            ) {
                onAddMembers()
            }
            .frame(maxWidth: .infinity)

        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 20)
        .background(Color("appBg"))
    }
}

#Preview {
    CreateProfileView(onAddMembers: {})
}

