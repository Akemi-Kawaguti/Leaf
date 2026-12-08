//
//  SegmentedControl.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

/// A two-segment control that switches between pending and completed tasks.
struct SegmentedControl: View {

    /// The selected section.
    @Binding var selection: TaskSection

    /// The task lists the control switches between.
    enum TaskSection {
        /// Tasks still to do ("A fazer").
        case toDo
        /// Completed tasks ("Concluídas").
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

    /// One segment, highlighted when it is selected.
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

