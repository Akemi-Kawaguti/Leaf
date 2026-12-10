//
//  WeeklyChartViewModel.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI
import Observation

/// Prepares the daily progress of the week for the bar chart: selection,
/// axis limit and the bars' entrance animation.
///
/// It receives real data from `ManagementReportViewModel.dailyProgress`.
@MainActor
@Observable
final class WeeklyChartViewModel {

    /// The bars of the week, one per day.
    private(set) var bars: [WeeklyTaskBar] = []
    /// The date under the user's finger on the chart, or `nil` when nothing is selected.
    var rawSelectedDate: Date?

    /// The household time zone.
    let timeZone: TimeZone
    /// ISO 8601 calendar in the household time zone. The chart uses it too.
    let calendar: Calendar
    private var animationTask: Task<Void, Never>?

    /// Creates a view model for the given household time zone.
    init(timeZone: TimeZone) {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone

        self.timeZone = timeZone
        self.calendar = calendar
    }

    // MARK: - Derived values

    /// The bar of the selected day, if any.
    var selectedBar: WeeklyTaskBar? {
        guard let rawSelectedDate else { return nil }

        return bars.first { calendar.isDate(rawSelectedDate, inSameDayAs: $0.day) }
    }

    /// Top of the Y axis: the highest daily total rounded up to a multiple of 3 (at least 3).
    var yMax: Int {
        let highest = bars.map(\.total).max() ?? 0
        return max(3, Int((Double(highest) / 3).rounded(.up)) * 3)
    }

    /// The values marked on the Y axis, in steps of 3.
    var yAxisValues: [Int] {
        Array(stride(from: 0, through: yMax, by: 3))
    }

    /// Whether any day of the week has tasks.
    var hasTasks: Bool {
        bars.contains { $0.total > 0 }
    }

    /// Whether the week is loaded and has no tasks on any day.
    ///
    /// It is `false` before the first load (no bars yet), so the screen does not flash
    /// the empty message while the report is still loading.
    var isEmptyWeek: Bool {
        !bars.isEmpty && !hasTasks
    }

    // MARK: - Updating

    /// Replaces the bars with a new week.
    ///
    /// Days that were already on screen keep their animated state, so a reload
    /// with the same days does not make every bar fall to zero and rise again.
    func update(with days: [DailyTaskProgress]) {
        let alreadyAnimated = Set(bars.filter(\.isAnimated).map(\.day))

        bars = days.map { day in
            WeeklyTaskBar(
                day: day.day,
                total: day.progress.total,
                completed: day.progress.completed,
                isAnimated: alreadyAnimated.contains(day.day)
            )
        }

        rawSelectedDate = nil
        animateBars()
    }

    // MARK: - Animation

    /// Raises the bars that are not animated yet, one after another, 50 milliseconds apart.
    private func animateBars() {
        animationTask?.cancel()

        animationTask = Task { [weak self] in
            guard let self else { return }

            for index in bars.indices where !bars[index].isAnimated {
                try? await Task.sleep(for: .milliseconds(50))
                guard !Task.isCancelled, index < bars.count else { return }

                withAnimation(.smooth) {
                    bars[index].isAnimated = true
                }
            }
        }
    }
}
//
