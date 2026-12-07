//
//  DownloadsChartViewModel.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI

@Observable
final class DownloadsChartViewModel {

    // MARK: - Estado
    var downloads: [Download] = Download.mockData
    var rawSelectedDate: Date?
    private var isAnimated = false

    // MARK: - Propriedades calculadas
    var selectedDownload: Download? {
        guard let rawSelectedDate else { return nil }
        return downloads.first {
            Calendar.current.isDate(rawSelectedDate, equalTo: $0.date, toGranularity: .month)
        }
    }

    var total: Int {
        downloads.reduce(0) { $0 + $1.value }
    }

    /// Limite do eixo Y: maior valor + 15%, arredondado para cima em milhares
    var yMax: Int {
        let maxValue = Double(downloads.map(\.value).max() ?? 0)
        return Int((maxValue * 1.15 / 1000).rounded(.up)) * 1000
    }

    // MARK: - Animação
    func animateChart() {
        guard !isAnimated else { return }
        isAnimated = true

        for index in downloads.indices {
            if index > 5 {
                // Barras novas (a partir da 7ª) aparecem sem delay
                downloads[index].isAnimated = true
            } else {
                let delay = Double(index) * 0.05
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self, index < self.downloads.count else { return }
                    withAnimation(.smooth) {
                        self.downloads[index].isAnimated = true
                    }
                }
            }
        }
    }

    func resetChartAnimation() {
        for index in downloads.indices {
            downloads[index].isAnimated = false
        }
        isAnimated = false
    }

    // MARK: - Ações
    /// Adiciona um mês novo com valor aleatório e reinicia a animação
    func addExtraData() {
        let lastDate = downloads.last?.date ?? .now
        let nextDate = Calendar.current.date(byAdding: .month, value: 1, to: lastDate)!
        downloads.append(.init(date: nextDate, value: Int.random(in: 1000...55000)))

        rawSelectedDate = nil
        resetChartAnimation()
        animateChart()
    }
}