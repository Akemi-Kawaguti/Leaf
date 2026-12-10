//
//  WeeklyChartEmptyStateTests.swift
//  LeafTests
//
//  Created by Isabella Avelina on 08/12/26.
//

// MARK: - Resumo dos testes
// O que cada teste faz:
// - notEmptyBeforeFirstLoad: antes de carregar (sem barras) a semana NÃO é vazia,
//   para o aviso não piscar durante o carregamento.
// - loadedWeekWithoutTasksIsEmpty: semana carregada com todos os totais em 0 é vazia.
// - loadedWeekWithTasksIsNotEmpty: semana com ao menos uma tarefa não é vazia.
// - weekBecomesNotEmptyAfterUpdate: ao recarregar com tarefas, deixa de ser vazia.

import Foundation
import Testing
@testable import Leaf

@Suite("Weekly chart empty state")
@MainActor
struct WeeklyChartEmptyStateTests {

    private let timeZone = TimeZone(identifier: "America/Sao_Paulo")!

    private func days(totals: [Int]) -> [DailyTaskProgress] {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone
        let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7))!

        return totals.enumerated().map { offset, total in
            DailyTaskProgress(
                day: calendar.date(byAdding: .day, value: offset, to: start)!,
                progress: TaskProgress(total: total, completed: 0)
            )
        }
    }

    @Test("Antes de carregar, a semana não é considerada vazia")
    func notEmptyBeforeFirstLoad() {
        let chart = WeeklyChartViewModel(timeZone: timeZone)

        #expect(chart.isEmptyWeek == false)
    }

    @Test("Semana carregada sem tarefas é vazia")
    func loadedWeekWithoutTasksIsEmpty() {
        let chart = WeeklyChartViewModel(timeZone: timeZone)

        chart.update(with: days(totals: [0, 0, 0, 0, 0, 0, 0]))

        #expect(chart.isEmptyWeek)
    }

    @Test("Semana com tarefas não é vazia")
    func loadedWeekWithTasksIsNotEmpty() {
        let chart = WeeklyChartViewModel(timeZone: timeZone)

        chart.update(with: days(totals: [0, 0, 2, 0, 0, 0, 0]))

        #expect(chart.isEmptyWeek == false)
    }

    @Test("Ao recarregar com tarefas, a semana deixa de ser vazia")
    func weekBecomesNotEmptyAfterUpdate() {
        let chart = WeeklyChartViewModel(timeZone: timeZone)
        chart.update(with: days(totals: [0, 0, 0, 0, 0, 0, 0]))
        #expect(chart.isEmptyWeek)

        chart.update(with: days(totals: [1, 0, 0, 0, 0, 0, 0]))

        #expect(chart.isEmptyWeek == false)
    }
}
//
