//
//  TaskView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import SwiftUI
import CloudKit
import Combine

struct TaskView: View {

    private let repository = CloudKitTaskRepository()

    @State private var taskList: (tasks: [CKRecord], failureCount: Int)?

    @State private var refreshID = UUID()

    @State private var showAddTask = false
    @State private var showEditTask = false

    @State private var selectedTask: TaskCardData?

    @State private var selectedSection: SegmentedControl.TaskSection = .toDo

    @State private var previewTasks: [TaskCardData] = [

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
            memberName: "Mirella",
            memberAvatar: "Avatar1",
            memberColor: "postItBlue",
            isPriority: false
        )
    ]

    private var filteredTasks: [TaskCardData] {

        previewTasks.filter { task in

            switch selectedSection {

            case .toDo:
                return !task.isCompleted

            case .completed:
                return task.isCompleted
            }
        }
    }
    var body: some View {

        NavigationStack {

            VStack(spacing: 16) {

                SegmentedControl(selection: $selectedSection)
                    .padding(.horizontal, 16)

                ScrollView(showsIndicators: false) {

                    TaskGrid(
                        tasks: filteredTasks,
                        onTaskTap: { task in
                            selectedTask = task
                        }
                    )
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)
                }

                Spacer(minLength: 0)
            }
            .navigationTitle("Tarefas")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {

                AppToolbar(
                    onNotificacoes: {
                    },
                    onAdicionar: {
                        showAddTask = true
                    }
                )
            }
            .sheet(isPresented: $showAddTask) {

                SheetAddTask()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(item: $selectedTask) { task in

                SheetTaskDetail(
                    task: task,
                    onEdit: {
                        showEditTask = true
                    },
                    onComplete: {
                        toggleTaskCompletion(task)
                    }
                )
                .sheet(isPresented: $showEditTask) {

                    SheetEditTask(
                        task: task,
                        onSave: { updatedTask in

                            updateTask(
                                updatedTask,
                                originalTask: task
                            )

                            selectedTask = updatedTask
                        }
                    )
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .householdDatabaseDidChange
            )
        ) { _ in
            refreshID = UUID()
        }
        .task(id: refreshID) {
            await reloadTasks()
        }
    }

    private func updateTask(
        _ updatedTask: TaskCardData,
        originalTask: TaskCardData
    ) {

        guard let index = previewTasks.firstIndex(
            where: { $0.id == originalTask.id }
        ) else {
            return
        }

        previewTasks[index] = updatedTask
    }

    private func toggleTaskCompletion(
        _ task: TaskCardData
    ) {

        guard let index = previewTasks.firstIndex(
            where: { $0.id == task.id }
        ) else {
            return
        }

        withAnimation(.easeInOut(duration: 0.25)) {

            previewTasks[index].isCompleted.toggle()

            selectedSection = previewTasks[index].isCompleted
                ? .completed
                : .toDo
        }
    }


    @MainActor
    private func reloadTasks() async {

        do {

            let result = try await repository.listTasks()

            try Task.checkCancellation()

            taskList = result

        } catch {

            guard !Task.isCancelled else {
                return
            }

            print("Failed to load household tasks: ", error)
        }
    }
}

#Preview {
    TaskView()
}
