//
//  ButtonAddMembers.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

struct ButtonAddMembers: View {
    var title: String = "Adicionar"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Circle()
                    .fill(Color("bottomColor"))
                    .frame(width: 49, height: 49)
                    .overlay {
                        Image(systemName: "plus")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(Color("AccentColor"))
                    }

                Text(title)
                    .font(.system(size: 13, weight: .heavy, design: .rounded))           .foregroundStyle(.primary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ButtonAddMembers(action: {})
        .padding()
        .background(Color("appBg"))
}


//
