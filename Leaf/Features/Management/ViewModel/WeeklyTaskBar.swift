//
//  WeeklyTaskBar.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Foundation

/// One day of the weekly chart: how many tasks the household had and how many were completed.
struct WeeklyTaskBar: Identifiable, Equatable {
    /// The start of the day in the household time zone.
    let day: Date
    /// The number of tasks of the day.
    let total: Int
    /// The number of tasks completed that day.
    let completed: Int
    /// Drives the entrance animation. The bar is drawn at zero until it is true.
    var isAnimated = false

    /// The day, which identifies the bar.
    var id: Date { day }
}
