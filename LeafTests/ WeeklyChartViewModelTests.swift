//
//   WeeklyChartViewModelTests.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//


// MARK: - Resumo dos testes
// O que cada teste faz:
// - emptyChartHasMinimumAxis: sem dados, o eixo Y vai até 3 e não há tarefas.
// - yMaxRoundsUpToMultipleOfThree: o limite do eixo Y é o maior total arredondado para cima em múltiplos de 3.
// - updateCreatesOneBarPerDay: update(with:) cria uma barra por dia e informa se há tarefas.
// - updateClearsSelection: update(with:) limpa o dia selecionado no gráfico.


import Foundation
import Testing
@testable import Leaf

@Suite("Weekly chart view model")
@MainActor
struct WeeklyChartViewModelTests {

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

    @Test("Sem dados, o eixo Y vai até 3 e não há tarefas")
    func emptyChartHasMinimumAxis() {
        let chart = WeeklyChartViewModel(timeZone: timeZone)

        #expect(chart.yMax == 3)
        #expect(chart.yAxisValues == [0, 3])
        #expect(chart.hasTasks == false)
    }

    @Test("O limite do eixo Y é o maior total arredondado para cima em múltiplos de 3")
    func yMaxRoundsUpToMultipleOfThree() {
        let chart = WeeklyChartViewModel(timeZone: timeZone)

        chart.update(with: days(totals: [1, 0, 0, 0, 0, 0, 0]))
        #expect(chart.yMax == 3)

        chart.update(with: days(totals: [3, 0, 0, 0, 0, 0, 0]))
        #expect(chart.yMax == 3)

        chart.update(with: days(totals: [4, 0, 0, 0, 0, 0, 0]))
        #expect(chart.yMax == 6)

        chart.update(with: days(totals: [0, 7, 0, 0, 0, 0, 0]))
        #expect(chart.yMax == 9)
        #expect(chart.yAxisValues == [0, 3, 6, 9])
    }

    @Test("update(with:) cria uma barra por dia e informa se há tarefas")
    func updateCreatesOneBarPerDay() {
        let chart = WeeklyChartViewModel(timeZone: timeZone)

        chart.update(with: days(totals: [0, 0, 2, 0, 0, 0, 0]))

        #expect(chart.bars.count == 7)
        #expect(chart.hasTasks)
    }

    @Test("update(with:) limpa a seleção")
    func updateClearsSelection() {
        let chart = WeeklyChartViewModel(timeZone: timeZone)
        chart.update(with: days(totals: [1, 1, 1, 1, 1, 1, 1]))
        chart.rawSelectedDate = chart.bars[2].day
        #expect(chart.selectedBar?.day == chart.bars[2].day)

        chart.update(with: days(totals: [2, 2, 2, 2, 2, 2, 2]))

        #expect(chart.rawSelectedDate == nil)
        #expect(chart.selectedBar == nil)
    }
}
