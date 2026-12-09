//
//  TaskReminderPlannerTests.swift
//  Leaf
//

// O que cada teste faz:
// - scheduledTaskGetsOneReminder: tarefa agendada no futuro gera um lembrete no horário.
// - pastTaskHasNoReminder: tarefa agendada no passado não gera lembrete.
// - unscheduledTaskHasNoReminder: tarefa sem data e sem repetição não gera lembrete.
// - repeatingTaskUsesScheduledTime: tarefa repetida gera lembretes nos dias escolhidos, no horário da data.
// - repeatingTaskWithoutDateUsesDefaultHour: tarefa repetida sem data usa o horário padrão (9h).
// - completedOccurrenceIsSkipped: ocorrência já concluída não gera lembrete.
// - limitKeepsSoonestReminders: o limite mantém os lembretes mais próximos.

import CloudKit
import Foundation
import Testing
@testable import Leaf

@Suite("Task reminder planner")
struct TaskReminderPlannerTests {

    private let timeZone = TimeZone(identifier: "America/Sao_Paulo")!

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    /// Quarta-feira, 9 de dezembro de 2026, 10h.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 10))!
    }

    private func date(day: Int, hour: Int, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    @Test("Tarefa agendada no futuro gera um lembrete no horário")
    func scheduledTaskGetsOneReminder() {
        let task = makeTaskRecord("t1", title: "Lixo", scheduledDate: date(day: 10, hour: 18, minute: 30))

        let reminders = TaskReminderPlanner().reminders(
            for: [task], completedRecordNames: [], now: now, timeZone: timeZone
        )

        #expect(reminders.count == 1)
        #expect(reminders.first?.fireDate == date(day: 10, hour: 18, minute: 30))
        #expect(reminders.first?.title == "Lixo")
        #expect(reminders.first?.id == "task-reminder-t1-2026-12-10")
    }

    @Test("Tarefa agendada no passado não gera lembrete")
    func pastTaskHasNoReminder() {
        let task = makeTaskRecord("t1", scheduledDate: date(day: 9, hour: 8))

        let reminders = TaskReminderPlanner().reminders(
            for: [task], completedRecordNames: [], now: now, timeZone: timeZone
        )

        #expect(reminders.isEmpty)
    }

    @Test("Tarefa sem data e sem repetição não gera lembrete")
    func unscheduledTaskHasNoReminder() {
        let reminders = TaskReminderPlanner().reminders(
            for: [makeTaskRecord("t1")], completedRecordNames: [], now: now, timeZone: timeZone
        )

        #expect(reminders.isEmpty)
    }

    @Test("Tarefa repetida gera lembretes nos dias escolhidos, no horário da data")
    func repeatingTaskUsesScheduledTime() {
        // Começa na segunda, 7/12, às 20h; repete às segundas e quartas.
        let task = makeTaskRecord(
            "t1",
            repeatDays: [WeekDay.monday.rawValue, WeekDay.wednesday.rawValue],
            scheduledDate: date(day: 7, hour: 20)
        )

        let reminders = TaskReminderPlanner(horizonDays: 7).reminders(
            for: [task], completedRecordNames: [], now: now, timeZone: timeZone
        )

        // Quarta 9/12 às 20h e segunda 14/12 às 20h.
        #expect(reminders.map(\.fireDate) == [date(day: 9, hour: 20), date(day: 14, hour: 20)])
    }

    @Test("Tarefa repetida sem data usa o horário padrão")
    func repeatingTaskWithoutDateUsesDefaultHour() {
        let task = makeTaskRecord("t1", repeatDays: [WeekDay.thursday.rawValue])

        let reminders = TaskReminderPlanner(horizonDays: 7).reminders(
            for: [task], completedRecordNames: [], now: now, timeZone: timeZone
        )

        #expect(reminders.map(\.fireDate) == [date(day: 10, hour: 9)])
    }

    @Test("Ocorrência já concluída não gera lembrete")
    func completedOccurrenceIsSkipped() {
        let task = makeTaskRecord("t1", scheduledDate: date(day: 10, hour: 18))

        let reminders = TaskReminderPlanner().reminders(
            for: [task],
            completedRecordNames: ["completion-t1-2026-12-10"],
            now: now,
            timeZone: timeZone
        )

        #expect(reminders.isEmpty)
    }

    @Test("O limite mantém os lembretes mais próximos")
    func limitKeepsSoonestReminders() {
        let tasks = (11...15).map { day in
            makeTaskRecord("t\(day)", scheduledDate: date(day: day, hour: 12))
        }

        let reminders = TaskReminderPlanner(limit: 2).reminders(
            for: tasks.reversed(), completedRecordNames: [], now: now, timeZone: timeZone
        )

        #expect(reminders.map(\.fireDate) == [date(day: 11, hour: 12), date(day: 12, hour: 12)])
    }
}
