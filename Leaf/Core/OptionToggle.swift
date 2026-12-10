//
//  OptionToggle.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 03/12/26.
//

import SwiftUI

/// A row with a label and a switch. Tapping anywhere on the row toggles the value.
struct OptionToggle: View {
    /// The label shown on the leading side.
    var text: String
    /// The value controlled by the switch.
    @Binding var isOn: Bool

    /// The label and the toggle.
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
