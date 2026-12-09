//
//  WeeklyReportTests.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//


// MARK: - Resumo dos testes
// O que cada teste faz:
// - weekHasSevenDaysStartingOnMonday: o relatório tem 7 dias e a semana começa na segunda-feira (ISO 8601).
// - taskInBothListsIsCountedOncePerDay: tarefa que aparece como pendente e concluída conta uma vez por dia.
// - tasksWithoutCreatorCountAsFailures: tarefas sem criador contam como falha e ficam fora do total por morador.
// - repositoryFailuresAreSummed: as falhas do repositório são somadas ao longo dos 7 dias.
// - listingErrorPropagates: um erro de listagem interrompe o relatório.


import CloudKit
import Foundation
import Testing
@testable import Leaf

@Suite("Household weekly report")
struct WeeklyReportTests {

    private let accountID = CKRecord.ID(recordName: "_account-1")
    private let timeZone = TimeZone(identifier: "America/Sao_Paulo")!

    /// Quarta-feira, 9 de dezembro de 2026, ao meio-dia no fuso da residência.
    private var wednesday: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 12))!
    }

    @Test("A semana tem 7 dias, começando na segunda-feira (ISO 8601)")
    func weekHasSevenDaysStartingOnMonday() async throws {
        let repository = FakeTaskRepository()

        let report = try await repository.weeklyReport(
            containing: wednesday,
            timeZone: timeZone,
            currentAccountID: accountID
        )

        #expect(report.days.count == 7)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        // No calendário gregoriano, segunda-feira = 2.
        #expect(calendar.component(.weekday, from: report.days[0].day) == 2)
        #expect(calendar.component(.weekday, from: report.days[6].day) == 1)
    }

    @Test("Uma tarefa que aparece como pendente e concluída conta uma vez por dia")
    func taskInBothListsIsCountedOncePerDay() async throws {
        let repository = FakeTaskRepository()
        let open = makeTaskRecord("aberta")
        let done = makeTaskRecord("feita")
        repository.pendingResult = (tasks: [open, done], failureCount: 0)
        repository.completedResult = (tasks: [done], failureCount: 0)

        let report = try await repository.weeklyReport(
            containing: wednesday,
            timeZone: timeZone,
            currentAccountID: accountID
        )

        for day in report.days {
            #expect(day.progress.total == 2)
            #expect(day.progress.completed == 1)
        }
    }

    @Test("Tarefas sem criador contam como falha e ficam fora do total por morador")
    func tasksWithoutCreatorCountAsFailures() async throws {
        let repository = FakeTaskRepository()
        repository.pendingResult = (tasks: [makeTaskRecord("a")], failureCount: 0)

        let report = try await repository.weeklyReport(
            containing: wednesday,
            timeZone: timeZone,
            currentAccountID: accountID
        )

        // 1 tarefa sem autor × 7 dias.
        #expect(report.failureCount == 7)
        #expect(report.byAccountName.isEmpty)
    }

    @Test("As falhas do repositório são somadas em todos os dias")
    func repositoryFailuresAreSummed() async throws {
        let repository = FakeTaskRepository()
        repository.pendingResult = (tasks: [], failureCount: 1)
        repository.completedResult = (tasks: [], failureCount: 2)

        let report = try await repository.weeklyReport(
            containing: wednesday,
            timeZone: timeZone,
            currentAccountID: accountID
        )

        #expect(report.failureCount == 21)
    }

    @Test("Um erro de listagem interrompe o relatório")
    func listingErrorPropagates() async {
        let repository = FakeTaskRepository()
        repository.listError = CloudKitError.cannotFindHousehold

        await #expect(throws: CloudKitError.cannotFindHousehold) {
            _ = try await repository.weeklyReport(
                containing: wednesday,
                timeZone: timeZone,
                currentAccountID: accountID
            )
        }
    }
}
