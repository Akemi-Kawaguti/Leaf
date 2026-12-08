//
//  MembersViewModel.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import CloudKit
import Foundation

@MainActor
@Observable
final class TaskEditorViewModel {
    var title: String
    var iconKey: String
    var scheduledDate: Date?
    var isPriority: Bool
    var repeatDays: Set<WeekDay>

    private(set) var isSaving = false
    private(set) var saveError: (any Error)?

    private let repository: any TaskRepositoryProtocol
    private let taskID: CKRecord.ID?

    init(
        repository: any TaskRepositoryProtocol,
        task: CKRecord? = nil
    ) {
        self.repository = repository
        self.taskID = task?.recordID

        title = task?["title"] as? String ?? ""
        iconKey = task?["iconKey"] as? String ?? ""
        scheduledDate = task?["scheduledDate"] as? Date
        isPriority = (task?["priority"] as? NSNumber)?.boolValue ?? false

        let storedDays = task?["repeatDays"] as? [String] ?? []
        repeatDays = Set(storedDays.compactMap(WeekDay.init(rawValue:)))
    }

    var canSave: Bool {
        !isSaving
            && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !iconKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func save() async -> Bool {
        guard canSave else { return false }

        isSaving = true
        saveError = nil

        let draft = ChoreDraft(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            iconKey: iconKey.trimmingCharacters(in: .whitespacesAndNewlines),
            scheduledDate: scheduledDate,
            isPriority: isPriority,
            repeatDays: repeatDays
        )

        do {
            if let taskID {
                try await repository.editTask(id: taskID, using: draft)
            } else {
                try await repository.createTask(draft)
            }

            isSaving = false
            return true
        } catch {
            saveError = error
            isSaving = false
            return false
        }
    }
}
