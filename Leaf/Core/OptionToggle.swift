//
//  OptionToggle.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 03/12/26.
//

import SwiftUI

struct OptionToggle: View {
    var text: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Text(text)

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Color("AccentColor"))
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation {
                isOn.toggle()
            }
        }
    }
}

#Preview {
    OptionToggle(text: "Toggle Text", isOn: .constant(true))
        .padding()
}
