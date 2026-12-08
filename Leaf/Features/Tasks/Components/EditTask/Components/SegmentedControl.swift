//
//  SegmentedControl.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

struct SegmentedControl: View {

    @Binding var selection: TaskSection

    enum TaskSection {
        case toDo
        case completed
    }

    var body: some View {
        HStack(spacing: 0) {
            segment(
                title: "A fazer",
                section: .toDo
            )

            segment(
                title: "Concluídas",
                section: .completed
            )
        }
        .padding(3)
        .background(Color(.systemGray5))
        .clipShape(Capsule())
    }

    private func segment(
        title: String,
        section: TaskSection
    ) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selection = section
            }
        } label: {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .background {
                    if selection == section {
                        Capsule()
                            .fill(Color(.systemBackground))
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    @Previewable @State var selection = SegmentedControl.TaskSection.toDo

    VStack {
        SegmentedControl(selection: $selection)
    }
    .padding()
}

