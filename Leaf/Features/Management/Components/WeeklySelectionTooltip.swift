//
//  WeeklySelectionTooltip.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI

/// The bubble shown above the selected day of the weekly chart.
struct WeeklySelectionTooltip: View {
    /// The number of completed tasks of the selected day.
    let completed: Int
    /// The number of tasks of the selected day.
    let total: Int
    /// The background color of the bubble.
    let color: Color

    /// The completed count and the total.
    var body: some View {
        VStack(spacing: 2) {
            Text("\(completed)/\(total)")
                .font(AppFont.title3.bold())
            Text("concluídas")
                .font(AppFont.caption1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10).fill(color.gradient))
    }
}
