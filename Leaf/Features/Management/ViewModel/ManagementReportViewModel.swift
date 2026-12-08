//
//  ManagementReportViewModel.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import CloudKit
import Foundation
import Observation

/// The task progress of one resident during the week.
struct ResidentWeeklyProgress: Identifiable {
    /// The resident.
    let resident: ResidentProfile
    /// The tasks the resident created that week, and how many were completed.
    let progress: TaskProgress

    /// The record ID of the resident.
    var id: CKRecord.ID {
        resident.id
    }
}

/// Loads the weekly report of the household for the management screen.
@MainActor
@Observable
final class ManagementReportViewModel {
    /// A day within the week being reported.
    private(set) var selectedDay: Date
    /// The report of the selected week, or `nil` before it loads.
    private(set) var report: HouseholdWeeklyReport?
    /// The residents to include in ``residentProgress``.
    private(set) var residents: [ResidentProfile] = []
    /// Whether the report is loading.
    private(set) var isLoading = false
    /// The error of the last load, if it failed.
    private(set) var loadError: (any Error)?

    private let repository: any TaskRepositoryProtocol
    private let currentAccountID: CKRecord.ID
    private let timeZone: TimeZone
    private var latestLoadID: UUID?

    /// Creates a view model for a household.
    ///
    /// - Parameters:
    ///   - repository: The repository that reads tasks.
    ///   - currentAccountID: The current iCloud account.
    ///   - timeZone: The household time zone.
    ///   - selectedDay: A day within the week to report first.
    init(
        repository: any TaskRepositoryProtocol,
        currentAccountID: CKRecord.ID,
        timeZone: TimeZone,
        selectedDay: Date = .now
    ) {
        self.repository = repository
        self.currentAccountID = currentAccountID
        self.timeZone = timeZone
        self.selectedDay = selectedDay
    }

    /// The progress of each day of the week.
    var dailyProgress: [DailyTaskProgress] {
        report?.days ?? []
    }

    /// The progress of each resident. A resident without tasks has zero progress.
    var residentProgress: [ResidentWeeklyProgress] {
        guard let report else { return [] }

        return residents.map { resident in
            ResidentWeeklyProgress(
                resident: resident,
                progress: report.byAccountName[resident.accountRecordName]
                    ?? TaskProgress()
            )
        }
    }

    /// The number of records that failed to load in the report.
    var failureCount: Int {
        report?.failureCount ?? 0
    }

    /// Replaces the residents listed in ``residentProgress``.
    func updateResidents(_ residents: [ResidentProfile]) {
        self.residents = residents
    }

    /// Loads the report of the week that contains a day.
    ///
    /// The current report is cleared first when the week changes. When loads
    /// overlap, only the latest one updates the state.
    func loadWeek(containing day: Date) async {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone

        if !calendar.isDate(day, equalTo: selectedDay, toGranularity: .weekOfYear) {
            report = nil
        }

        selectedDay = day
        let loadID = UUID()
        latestLoadID = loadID
        isLoading = true
        loadError = nil

        do {
            let result = try await repository.weeklyReport(
                containing: day,
                timeZone: timeZone,
                currentAccountID: currentAccountID
            )

            guard latestLoadID == loadID else { return }
            try Task.checkCancellation()
            report = result
        } catch {
            if latestLoadID == loadID && !Task.isCancelled {
                loadError = error
            }
        }
        
        if latestLoadID == loadID {
            isLoading = false
        }
    }

    /// Loads the report of the selected week again.
    func reload() async {
        await loadWeek(containing: selectedDay)
    }
}
