//
//  WeeklyTasksBarChart.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI
import Charts

/// Total tasks (light bar) and completed tasks (solid bar) for each day of the week.
struct WeeklyTasksBarChart: View {
    /// The bars, the selection and the axes of the chart.
    let viewModel: WeeklyChartViewModel
    /// The color of the bars.
    let color: Color

    /// The chart with a pair of bars for each day.
    var body: some View {
        @Bindable var viewModel = viewModel

        Chart {
            if let selected = viewModel.selectedBar {
                RuleMark(x: .value("Dia selecionado", selected.day, unit: .day))
                    .foregroundStyle(.secondary.opacity(0.3))
                    .annotation(
                        position: .top,
                        overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                    ) {
                        WeeklySelectionTooltip(
                            completed: selected.completed,
                            total: selected.total,
                            color: color
                        )
                    }
            }

            ForEach(viewModel.bars) { bar in
                BarMark(
                    x: .value("Dia", bar.day, unit: .day),
                    y: .value("Total de tarefas", bar.isAnimated ? bar.total : 0),
                    stacking: .unstacked
                )
                .foregroundStyle(color.opacity(0.25))
                .opacity(opacity(for: bar))

                BarMark(
                    x: .value("Dia", bar.day, unit: .day),
                    y: .value("Tarefas concluídas", bar.isAnimated ? bar.completed : 0),
                    stacking: .unstacked
                )
                .foregroundStyle(color)
                .opacity(opacity(for: bar))
            }
        }
        .chartYScale(domain: 0...viewModel.yMax)
        .chartXSelection(value: $viewModel.rawSelectedDate.animation(.easeInOut))
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(weekdayLabel(for: date))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: viewModel.yAxisValues) {
                AxisValueLabel()
                AxisGridLine()
            }
        }
        .environment(\.calendar, viewModel.calendar)
        .environment(\.timeZone, viewModel.timeZone)
        .frame(height: 220)
    }

    /// The opacity of a bar: hidden until animated, and dimmed when another day is selected.
    private func opacity(for bar: WeeklyTaskBar) -> Double {
        guard bar.isAnimated else { return 0 }
        guard viewModel.rawSelectedDate != nil else { return 1 }
        return bar.id == viewModel.selectedBar?.id ? 1 : 0.4
    }

    /// "seg", "ter"... without the trailing dot of the abbreviated style.
    private func weekdayLabel(for date: Date) -> String {
        var style = Date.FormatStyle(
            locale: Locale(identifier: "pt_BR"),
            calendar: viewModel.calendar,
            timeZone: viewModel.timeZone
        )
        style = style.weekday(.abbreviated)

        return date.formatted(style).replacingOccurrences(of: ".", with: "")
    }
}
