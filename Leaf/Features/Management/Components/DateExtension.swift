//
//  DateExtension.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import Foundation

/// Convenience helpers for building dates.
extension Date {
    /// Creates the date at the start of a day, in the current calendar.
    ///
    /// - Parameters:
    ///   - year: The year.
    ///   - month: The month, from 1 to 12.
    ///   - day: The day of the month.
    /// - Returns: The start of the day.
    ///
    /// - Important: Stops the app if the components do not form a valid date.
    static func from(year: Int, month: Int, day: Int) -> Date {
        let components = DateComponents(year: year, month: month, day: day)
        return Calendar.current.date(from: components)!
    }
}
