//
//  TaskEditorViewModelTests..swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//

// O que cada teste faz:
// - cannotSaveWithoutTitle: não permite salvar sem título.
// - cannotSaveWithBlankTitle: não permite salvar com título só de espaços.
// - newTaskStartsWithGeneralIcon: uma tarefa nova começa com o ícone Geral e pode ser salva.
// - cannotSaveWithoutIcon: não permite salvar com a chave de ícone vazia.
// - canSaveWithTitleAndIcon: permite salvar quando título e ícone estão preenchidos.
// - titleAboveValidatorLimitIsNotSavable: não permite salvar título acima do limite do TaskTitleValidator.
// - titleWithBlockedTermIsNotSavable: não permite salvar título com termo bloqueado e informa o motivo.
// - saveCreatesNewTask: sem tarefa existente, save() cria uma tarefa e apara os espaços dos campos.
// - saveEditsExistingTask: com tarefa existente, save() edita em vez de criar.
// - saveFailureKeepsError: se o repositório falhar, save() devolve false e guarda o erro.
// - saveDoesNothingWhenInvalid: save() não chama o repositório quando os dados são inválidos.
// - initLoadsFieldsFromRecord: preenche os campos a partir do registro e ignora dias de repetição inválidos.

import CloudKit
import Foundation
import Testing
@testable import Leaf

@Suite("Task editor view model")
@MainActor
struct TaskEditorViewModelTests {

    // MARK: - canSave

    @Test("Não salva sem título")
    func cannotSaveWithoutTitle() {
        let editor = TaskEditorViewModel(repository: FakeTaskRepository())
        editor.iconKey = "Dish"

        #expect(editor.canSave == false)
    }

    @Test("Não salva com título só de espaços")
    func cannotSaveWithBlankTitle() {
        let editor = TaskEditorViewModel(repository: FakeTaskRepository())
        editor.title = "   "
        editor.iconKey = "Dish"

        #expect(editor.canSave == false)
    }

    @Test("Uma tarefa nova começa com Geral selecionado e pode ser salva")
    func newTaskStartsWithGeneralIcon() async {
        let repository = FakeTaskRepository()
        let editor = TaskEditorViewModel(repository: repository)
        editor.title = "Organizar a casa"

        #expect(TaskIconChoice.allCases.first == .general)
        #expect(editor.iconKey == "House")

        let saved = await editor.save()

        #expect(saved)
        #expect(repository.createdDrafts.first?.iconKey == "House")
    }

    @Test("Uma chave de ícone vazia impede o salvamento")
    func cannotSaveWithoutIcon() {
        let editor = TaskEditorViewModel(repository: FakeTaskRepository())
        editor.title = "Organizar a casa"
        editor.iconKey = ""

        #expect(!editor.canSave)
    }

    @Test("Salva com título e ícone preenchidos")
    func canSaveWithTitleAndIcon() {
        let editor = TaskEditorViewModel(repository: FakeTaskRepository())
        editor.title = "Lavar a louça"
        editor.iconKey = "Dish"

        #expect(editor.canSave)
    }

    @Test("Título acima do limite do TaskTitleValidator não pode ser salvo")
    func titleAboveValidatorLimitIsNotSavable() {
        let editor = TaskEditorViewModel(repository: FakeTaskRepository())
        editor.title = String(repeating: "A", count: TaskTitleValidator.maxLength + 1)
        editor.iconKey = "Dish"

        #expect(editor.canSave == false)
        #expect(editor.titleIssue == .tooLong(maximum: TaskTitleValidator.maxLength))
    }

    @Test("Título com termo bloqueado não pode ser salvo")
    func titleWithBlockedTermIsNotSavable() {
        let editor = TaskEditorViewModel(repository: FakeTaskRepository())
        editor.title = "Esconder a droga"
        editor.iconKey = "Dish"

        #expect(editor.canSave == false)
        #expect(editor.titleIssue == .blockedTerm)
    }

    // MARK: - save

    @Test("Sem tarefa existente, save() cria uma tarefa com os campos aparados")
    func saveCreatesNewTask() async {
        let repository = FakeTaskRepository()
        let editor = TaskEditorViewModel(repository: repository)
        editor.title = "  Lavar a louça  "
        editor.iconKey = " Dish "
        editor.repeatDays = [.monday, .friday]

        let saved = await editor.save()

        #expect(saved)
        #expect(repository.editedTasks.isEmpty)
        #expect(repository.createdDrafts.count == 1)

        let draft = repository.createdDrafts[0]
        #expect(draft.title == "Lavar a louça")
        #expect(draft.iconKey == "Dish")
        #expect(draft.repeatDays == [.monday, .friday])
        #expect(draft.scheduledDate == nil)
    }

    @Test("Com tarefa existente, save() edita em vez de criar")
    func saveEditsExistingTask() async {
        let repository = FakeTaskRepository()
        let record = makeTaskRecord("t1", title: "Varrer", iconKey: "Sweeping")
        let editor = TaskEditorViewModel(repository: repository, task: record)
        editor.title = "Varrer a sala"

        let saved = await editor.save()

        #expect(saved)
        #expect(repository.createdDrafts.isEmpty)
        #expect(repository.editedTasks.count == 1)
        #expect(repository.editedTasks[0].id == record.recordID)
        #expect(repository.editedTasks[0].draft.title == "Varrer a sala")
    }

    @Test("Se o repositório falhar, save() devolve false e guarda o erro")
    func saveFailureKeepsError() async {
        let repository = FakeTaskRepository()
        repository.mutationError = CloudKitError.cannotFindHousehold
        let editor = TaskEditorViewModel(repository: repository)
        editor.title = "Lavar a louça"
        editor.iconKey = "Dish"

        let saved = await editor.save()

        #expect(saved == false)
        #expect(editor.saveError != nil)
        #expect(editor.isSaving == false)
    }

    @Test("save() não faz nada quando canSave é falso")
    func saveDoesNothingWhenInvalid() async {
        let repository = FakeTaskRepository()
        let editor = TaskEditorViewModel(repository: repository)

        let saved = await editor.save()

        #expect(saved == false)
        #expect(repository.createdDrafts.isEmpty)
    }

    // MARK: - Carregando de um registro

    @Test("Os campos são preenchidos a partir do registro e dias inválidos são ignorados")
    func initLoadsFieldsFromRecord() {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let record = makeTaskRecord(
            "t2",
            title: "Regar plantas",
            iconKey: "Plants",
            repeatDays: ["monday", "invalido", "friday"],
            scheduledDate: date
        )

        let editor = TaskEditorViewModel(repository: FakeTaskRepository(), task: record)

        #expect(editor.title == "Regar plantas")
        #expect(editor.iconKey == "Plants")
        #expect(editor.scheduledDate == date)
        #expect(editor.repeatDays == [.monday, .friday])
    }
}
