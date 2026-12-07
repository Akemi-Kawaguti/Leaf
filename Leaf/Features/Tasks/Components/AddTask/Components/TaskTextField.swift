//
//  TaskTextField.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import SwiftUI

struct TaskTextField: View {


    @Binding var text: String

    var placeholder: String = "Título"

    var body: some View {
        TextField(placeholder, text: $text)
            .font(.system(size: 14, weight: .regular))
            .foregroundStyle(.primary)
            .tint(Color("AccentColor"))
            .padding(.horizontal, 16)
            .frame(height: 53)
            .background(Color(.systemGray6))
            .clipShape(Capsule())
    }
}


#Preview {
    @Previewable @State var text = ""

    VStack(spacing: 16) {

        TaskTextField(
            text: $text,
            placeholder: "Título"
        )

    }
    .padding(16)
    .background(Color(.systemBackground))
}
