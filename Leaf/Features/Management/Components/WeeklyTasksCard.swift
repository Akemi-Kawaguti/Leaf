//
//  WeeklyTasksCard.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI

/// Card "Tarefas concluídas essa semana".
struct WeeklyTasksCard: View {
    /// The data of the chart.
    let chart: WeeklyChartViewModel
    /// The color of the chart and its legend.
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tarefas concluídas essa semana")
                .font(AppFont.bodyEmphasized)

            HStack(spacing: 16) {
                legend(color: color.opacity(0.25), title: "Total de tarefas")
                legend(color: color, title: "Tarefas concluídas")
            }

            WeeklyTasksBarChart(viewModel: chart, color: color)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: .rect(cornerRadius: 16))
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
