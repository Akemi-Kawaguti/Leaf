//
//  TaskViewModelTests.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//


// MARK: - Resumo dos testes
// O que cada teste faz:
// - reloadFillsListsAndSumsFailures: reload() preenche pendentes e concluídas e soma as falhas das duas listas.
// - reloadStoresLoadError: reload() guarda o erro quando a listagem falha.
// - taskWithoutCreatorCannotBeManaged: tarefa sem criador conhecido não pode ser gerenciada.
// - completeIsRejectedForNonCreator: complete() é recusado e não chama o repositório se o usuário não é o criador.
// - deleteIsRejectedForNonCreator: delete() é recusado e não chama o repositório se o usuário não é o criador.
// - noSelectedResidentShowsEverything: sem morador selecionado no filtro, todas as tarefas ficam visíveis.

import CloudKit
import Foundation
import Testing
@testable import Leaf

@Suite("Task view model")
@MainActor
struct TaskViewModelTests {

    private let accountID = CKRecord.ID(recordName: "_account-1")
    private let timeZone = TimeZone(identifier: "America/Sao_Paulo")!

    private func makeModel(_ repository: FakeTaskRepository) -> TaskViewModel {
        TaskViewModel(
            repository: repository,
            currentAccountID: accountID,
            timeZone: timeZone
        )
    }

    // MARK: - reload

    @Test("reload() preenche pendentes e concluídas e soma as falhas")
    func reloadFillsListsAndSumsFailures() async {
        let repository = FakeTaskRepository()
        repository.pendingResult = (tasks: [makeTaskRecord("a"), makeTaskRecord("b")], failureCount: 1)
        repository.completedResult = (tasks: [makeTaskRecord("c")], failureCount: 2)
        let model = makeModel(repository)

        await model.reload()

        #expect(model.pendingTasks.count == 2)
        #expect(model.completedTasks.count == 1)
        #expect(model.failureCount == 3)
        #expect(model.loadError == nil)
        #expect(model.isLoading == false)
    }

    @Test("reload() guarda o erro quando a listagem falha")
    func reloadStoresLoadError() async {
        let repository = FakeTaskRepository()
        repository.listError = CloudKitError.cannotFindHousehold
        let model = makeModel(repository)

        await model.reload()

        #expect(model.loadError != nil)
        #expect(model.pendingTasks.isEmpty)
        #expect(model.isLoading == false)
    }

    // MARK: - Regra "só o criador gerencia"

    @Test("Tarefa sem criador conhecido não pode ser gerenciada")
    func taskWithoutCreatorCannotBeManaged() {
        let model = makeModel(FakeTaskRepository())

        #expect(model.canManage(makeTaskRecord("a")) == false)
    }

    @Test("complete() é recusado e não chama o repositório quando o usuário não é o criador")
    func completeIsRejectedForNonCreator() async {
        let repository = FakeTaskRepository()
        let model = makeModel(repository)

        let completed = await model.complete(makeTaskRecord("a"))

        #expect(completed == false)
        #expect(repository.completedIDs.isEmpty)
    }

    @Test("delete() é recusado e não chama o repositório quando o usuário não é o criador")
    func deleteIsRejectedForNonCreator() async {
        let repository = FakeTaskRepository()
        let model = makeModel(repository)

        let deleted = await model.delete(makeTaskRecord("a"))

        #expect(deleted == false)
        #expect(repository.deletedIDs.isEmpty)
    }

    // MARK: - Filtro por morador

    @Test("Sem morador selecionado, todas as tarefas ficam visíveis")
    func noSelectedResidentShowsEverything() async {
        let repository = FakeTaskRepository()
        repository.pendingResult = (tasks: [makeTaskRecord("a"), makeTaskRecord("b")], failureCount: 0)
        repository.completedResult = (tasks: [makeTaskRecord("c")], failureCount: 0)
        let model = makeModel(repository)

        await model.reload()

        #expect(model.visiblePendingTasks.count == 2)
        #expect(model.visibleCompletedTasks.count == 1)
    }
    
    @Test("A Home carrega as pendências sem consultar a lista de concluídas")
    func homeReadsOnlyPendingTasks() async {
        let repository = FakeTaskRepository()
        repository.pendingResult = ([makeTaskRecord("a")], 0)

        let model = TaskViewModel(
            repository: repository,
            currentAccountID: accountID,
            timeZone: timeZone,
            pendingOnly: true
        )

        await model.reload()

        #expect(model.pendingTasks.count == 1)
        #expect(repository.completedListReads == 0)
        #expect(model.loadError == nil)
    }
}
