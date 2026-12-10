//
//  WeeklyTasksCard.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI

/// Card "Tarefas concluídas essa semana".
///
/// When the week is loaded but has no tasks, the card shows a message instead of an
/// empty chart.
struct WeeklyTasksCard: View {
    /// The data of the chart.
    let chart: WeeklyChartViewModel
    /// The color of the chart and its legend.
    let color: Color

    /// The height of the chart. The empty message uses the same height, so the card
    /// does not change size when the first task is created.
    private let chartHeight: CGFloat = 220

    /// The title, the legend and the chart.
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tarefas concluídas essa semana")
                .font(AppFont.bodyEmphasized)

            if chart.isEmptyWeek {
                emptyState
            } else {
                HStack(spacing: 16) {
                    legend(color: color.opacity(0.25), title: "Total de tarefas")
                    legend(color: color, title: "Tarefas concluídas")
                }

                WeeklyTasksBarChart(viewModel: chart, color: color)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16))
    }

    /// The message shown when the week has no tasks.
    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 36))
                .foregroundStyle(color.opacity(0.6))
                .accessibilityHidden(true)

            Text("Nenhuma tarefa nesta semana")
                .font(AppFont.bodyEmphasized)
                .multilineTextAlignment(.center)

            Text("Quando houver tarefas, o andamento da semana aparece aqui.")
                .font(AppFont.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .frame(height: chartHeight)
        .accessibilityElement(children: .combine)
    }

    /// One legend item: a colored dot and a title.
    private func legend(color: Color, title: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(title)
                .font(AppFont.caption1)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Previews

/// A chart view model with one bar per day of a week and the given daily totals.
@MainActor
private func previewChart(totals: [Int], completed: [Int]) -> WeeklyChartViewModel {
    let timeZone = TimeZone.current
    let chart = WeeklyChartViewModel(timeZone: timeZone)

    var calendar = Calendar(identifier: .iso8601)
    calendar.timeZone = timeZone
    let weekStart = calendar.dateInterval(of: .weekOfYear, for: .now)?.start ?? .now

    let days = totals.indices.map { offset in
        DailyTaskProgress(
            day: calendar.date(byAdding: .day, value: offset, to: weekStart) ?? weekStart,
            progress: TaskProgress(total: totals[offset], completed: completed[offset])
        )
    }
    chart.update(with: days)
    return chart
}

#Preview("Semana vazia") {
    WeeklyTasksCard(
        chart: previewChart(totals: [0, 0, 0, 0, 0, 0, 0], completed: [0, 0, 0, 0, 0, 0, 0]),
        color: .green
    )
    .padding()
}

#Preview("Semana vazia (escuro)") {
    WeeklyTasksCard(
        chart: previewChart(totals: [0, 0, 0, 0, 0, 0, 0], completed: [0, 0, 0, 0, 0, 0, 0]),
        color: .green
    )
    .padding()
    .preferredColorScheme(.dark)
}

#Preview("Semana com tarefas") {
    WeeklyTasksCard(
        chart: previewChart(totals: [2, 3, 1, 4, 0, 2, 1], completed: [1, 3, 0, 2, 0, 1, 1]),
        color: .green
    )
    .padding()
}

#Preview("Carregando (sem barras ainda)") {
    WeeklyTasksCard(
        chart: WeeklyChartViewModel(timeZone: .current),
        color: .green
    )
    .padding()
}
//
