//
//  DownloadsBarChart.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI
import Charts

struct DownloadsBarChart: View {
    let downloads: [Download]
    let selected: Download?
    let yMax: Int
    @Binding var rawSelectedDate: Date?

    var body: some View {
        Chart {
            if let selected {
                RuleMark(x: .value("Selecionado Mês", selected.date, unit: .month))
                    .foregroundStyle(.secondary.opacity(0.3))
                    .annotation(
                        position: .top,
                        overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                    ) {
                        SelectionTooltip(date: selected.date, value: selected.value)
                    }
            }

            ForEach(downloads) { download in
                BarMark(
                    x: .value("Month", download.date, unit: .month),
                    y: .value("Downloads", download.isAnimated ? download.value : 0)
                )
                .foregroundStyle(Color.pink.gradient)
                .opacity(opacity(for: download))
            }
        }
        .chartYScale(domain: 0...yMax)
        .chartXSelection(value: $rawSelectedDate.animation(.easeInOut))
        .chartXAxis {
            AxisMarks {
                AxisValueLabel()
                AxisGridLine()
            }
        }
        .chartYAxis {
            AxisMarks {
                AxisValueLabel()
                AxisGridLine()
            }
        }
        .frame(height: 250)
    }

    private func opacity(for download: Download) -> Double {
        guard download.isAnimated else { return 0 }
        guard rawSelectedDate != nil else { return 1 }
        return download.id == selected?.id ? 1 : 0.3
    }
}