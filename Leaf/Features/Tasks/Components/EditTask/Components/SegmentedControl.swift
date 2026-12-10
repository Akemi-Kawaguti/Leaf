//
//  SegmentedControl.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

/// A two-segment control that switches between pending and completed tasks.
struct SegmentedControl: View {
    
    @Environment(\.colorScheme) private var colorScheme
    
    /// The selected section.
    @Binding var selection: TaskSection
    @Namespace private var animation
    
    /// The task lists the control switches between.
    enum TaskSection: String, CaseIterable {
        /// Tasks still to do ("A fazer").
        case toDo = "A Fazer"
        /// Completed tasks ("Concluídas").
        case completed = "Concluídas"
    }
    
    /// The segments and the selected one.
    var body: some View {
        HStack(spacing: 5) {
            ForEach(TaskSection.allCases, id: \.self) { tab in
                Text(tab.rawValue)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity)
                    .background {
                        if selection == tab {
                            Capsule()
                                .fill(Color(uiColor: colorScheme == .dark ? .systemGray2 : .white))
                                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                                .matchedGeometryEffect(id: "background", in: animation)
                        }
                    }
                    .contentShape(Capsule())
                    .onTapGesture {
                        withAnimation(.snappy(duration: 0.3)) {
                            selection = tab
                        }
                    }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(4)
        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
    }
}

#Preview {
    @Previewable @State var selection: SegmentedControl.TaskSection = .toDo
    
    VStack {
        SegmentedControl(selection: $selection)
    }
    .padding()
}

