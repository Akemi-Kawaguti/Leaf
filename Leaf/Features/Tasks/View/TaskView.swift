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

    var body: some View {
        NavigationStack {
            VStack {
                Spacer()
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

    @MainActor
    private func reloadTasks() async {
        do {
            let result = try await repository.listTasks()
            try Task.checkCancellation()
            taskList = result
        } catch {
            guard !Task.isCancelled else { return }
            print("Failed to load household tasks: ", error)
        }
    }
}

#Preview {
    TaskView()
}

