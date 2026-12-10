//
//  FakeTaskRepository.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//


// O que este arquivo faz:
// - FakeTaskRepository: repositório de tarefas em memória, usado no lugar do CloudKit.
//   Guarda o que foi criado, editado, concluído e excluído, e devolve as listas que o teste configurar.
//   Também pode simular erros (mutationError e listError).
// - makeTaskRecord(...): cria um registro "Task" local para usar nos testes.
//   Atenção: ele não tem criador, pois o CloudKit só preenche isso ao salvar.


import CloudKit
import Foundation
@testable import Leaf

/// Repositório de tarefas em memória. Registra as chamadas e devolve o que o teste configurar.
final class FakeTaskRepository: TaskRepositoryProtocol {

    var createdDrafts: [ChoreDraft] = []
    var editedTasks: [(id: CKRecord.ID, draft: ChoreDraft)] = []
    var completedIDs: [CKRecord.ID] = []
    var deletedIDs: [CKRecord.ID] = []
    private(set) var completedListReads = 0

    /// Se definido, `createTask`, `editTask`, `completeTask` e `deleteTask` lançam este erro.
    var mutationError: (any Error)?
    /// Se definido, as listagens lançam este erro.
    var listError: (any Error)?

    var pendingResult: (tasks: [CKRecord], failureCount: Int) = ([], 0)
    var completedResult: (tasks: [CKRecord], failureCount: Int) = ([], 0)

    @discardableResult
    func createTask(_ draft: ChoreDraft) async throws -> CKRecord {
        if let mutationError {
            throw mutationError
        }

        createdDrafts.append(draft)

        return makeTaskRecord(
            UUID().uuidString,
            title: draft.title,
            iconKey: draft.iconKey,
            repeatDays: draft.repeatDays.map(\.rawValue).sorted(),
            scheduledDate: draft.scheduledDate
        )
    }

    func createHousehold() async throws {}

    func prepareHouseholdShare() async throws -> CKShare {
        CKShare(recordZoneID: CKRecordZone.ID(
            zoneName: "Household",
            ownerName: CKCurrentUserDefaultName
        ))
    }

    func acceptHouseholdInvitation(_ metadata: CKShare.Metadata) async throws {}

    func listTasks() async throws -> (tasks: [CKRecord], failureCount: Int) {
        if let listError { throw listError }
        return (
            tasks: pendingResult.tasks + completedResult.tasks,
            failureCount: pendingResult.failureCount + completedResult.failureCount
        )
    }
    
    func listTaskOverview(on day: Date, timeZone: TimeZone) async throws -> (pending: [CKRecord], completed: [CKRecord], failureCount: Int) {
        if let listError { throw listError }

        return (
            pending: pendingResult.tasks,
            completed: completedResult.tasks,
            failureCount: pendingResult.failureCount + completedResult.failureCount
        )
    }

    func listPendingTasks(for day: Date, timeZone: TimeZone) async throws -> (tasks: [CKRecord], failureCount: Int) {
        if let listError { throw listError }
        return pendingResult
    }

    func listCompletedTasks(for day: Date, timeZone: TimeZone) async throws -> (tasks: [CKRecord], failureCount: Int) {
        completedListReads += 1
        if let listError { throw listError }
        return completedResult
    }

    func completeTask(id: CKRecord.ID, occurrenceDate: Date, timeZone: TimeZone) async throws -> CKRecord {
        if let mutationError { throw mutationError }
        completedIDs.append(id)
        return CKRecord(
            recordType: "Completion",
            recordID: CKRecord.ID(recordName: "completion-\(id.recordName)", zoneID: id.zoneID)
        )
    }

    func editTask(id: CKRecord.ID, using draft: ChoreDraft) async throws {
        if let mutationError { throw mutationError }
        editedTasks.append((id: id, draft: draft))
    }

    func deleteTask(id: CKRecord.ID) async throws -> CKRecord.ID {
        if let mutationError { throw mutationError }
        deletedIDs.append(id)
        return id
    }

    func registerHouseholdSubscriptions() async throws {}

    func householdContext() async throws -> HouseholdContext {
        throw CloudKitError.cannotFindHousehold
    }
}

/// Cria um registro `Task` local (sem criador, pois o CloudKit só preenche isso ao salvar).
func makeTaskRecord(
    _ name: String,
    title: String = "Tarefa",
    iconKey: String = "Dish",
    repeatDays: [String] = [],
    scheduledDate: Date? = nil,
    zoneName: String = "Household"
) -> CKRecord {
    let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
    let record = CKRecord(
        recordType: "Task",
        recordID: CKRecord.ID(recordName: name, zoneID: zoneID)
    )
    record["title"] = title
    record["iconKey"] = iconKey
    record["repeatDays"] = repeatDays
    record["scheduledDate"] = scheduledDate
    return record
}
