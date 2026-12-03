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
    
    let repository: any TaskRepositoryProtocol
    
    @State private var taskList: (tasks: [CKRecord], failureCount: Int)?
    @State private var refreshID = UUID()
    
    var body: some View {
        VStack {
            
        }
        .onReceive(NotificationCenter.default.publisher(for: .householdDatabaseDidChange)) { _ in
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
    TaskView(repository: CloudKitTaskRepository())
}
