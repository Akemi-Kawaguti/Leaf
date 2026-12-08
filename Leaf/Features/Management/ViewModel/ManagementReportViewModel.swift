//
//  ManagementReportViewModel.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import CloudKit
import Foundation
import Observation

struct ResidentWeeklyProgress: Identifiable {
    let resident: ResidentProfile
    let progress: TaskProgress

    var id: CKRecord.ID {
        resident.id
    }
}

@MainActor
@Observable
final class ManagementReportViewModel {
    private(set) var selectedDay: Date
    private(set) var report: HouseholdWeeklyReport?
    private(set) var residents: [ResidentProfile] = []
    private(set) var isLoading = false
    private(set) var loadError: (any Error)?

    private let repository: any TaskRepositoryProtocol
    private let currentAccountID: CKRecord.ID
    private let timeZone: TimeZone
    private var latestLoadID: UUID?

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

    var dailyProgress: [DailyTaskProgress] {
        report?.days ?? []
    }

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

    var failureCount: Int {
        report?.failureCount ?? 0
    }

    func updateResidents(_ residents: [ResidentProfile]) {
        self.residents = residents
    }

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

    func reload() async {
        await loadWeek(containing: selectedDay)
    }
}
