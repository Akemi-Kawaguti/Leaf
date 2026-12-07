//
//  DownloadsChartScreen.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

struct DownloadsChartScreen: View {
    @State private var viewModel = DownloadsChartViewModel()

    var body: some View {
        @Bindable var viewModel = viewModel

        NavigationStack {
            VStack {
                VStack(alignment: .leading, spacing: 12) {
                    ChartHeaderView(title: "Titulo Grande", total: viewModel.total)

                    DownloadsBarChart(
                        downloads: viewModel.downloads,
                        selected: viewModel.selectedDownload,
                        yMax: viewModel.yMax,
                        rawSelectedDate: $viewModel.rawSelectedDate
                    )
                }
                .padding()
                .background(.background, in: .rect(cornerRadius: 10))

                Spacer(minLength: 0)
            }
            .padding()
            .background(.gray.opacity(0.12))
            .navigationTitle("Animated Chart")
            .onAppear(perform: viewModel.animateChart)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Trigger", action: viewModel.addExtraData)
                }
            }
        }
    }
}

#Preview {
    DownloadsChartScreen()
}
