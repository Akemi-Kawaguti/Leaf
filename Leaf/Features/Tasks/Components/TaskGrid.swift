//
//  TaskGrid.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

/// A grid of ``TaskCard`` views.
struct TaskGrid: View {

    /// The tasks to show.
    let tasks: [TaskCardData]
    /// Called with the task the user taps.
    var onTaskTap: (TaskCardData) -> Void = { _ in }

    private let columns = [
        GridItem(.adaptive(minimum: 179, maximum: 179), spacing: 12)
    ]

    var body: some View {
        LazyVGrid(
            columns: columns,
            alignment: .center,
            spacing: 12
        ) {
            ForEach(tasks) { task in
                Button {
                    onTaskTap(task)
                } label: {
                    TaskCard(
                        title: task.title,
                        date: task.date,
                        icon: task.icon,
                        memberName: task.memberName,
                        memberAvatar: task.memberAvatar,
                        memberColor: task.memberColor
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    let tasks = [
        TaskCardData(
            title: "Lavar a louça",
            date: "13 dez. 2026",
            icon: "Dish",
            memberName: "Mirella",
            memberAvatar: "Avatar5",
            memberColor: "postItPink",
            isPriority: true
        ),
        TaskCardData(
            title: "Organizar o quarto",
            date: "14 dez. 2026",
            icon: "Cleaning",
            memberName: "Marcus",
            memberAvatar: "Avatar1",
            memberColor: "postItBlue",
            isPriority: false
        )
    ]

    ScrollView {
        TaskGrid(tasks: tasks)
            .padding(.horizontal, 8)
            .padding(.vertical, 16)
    }
}


