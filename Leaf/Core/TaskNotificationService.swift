//
//  TaskNotificationService.swift
//  Leaf
//

import CloudKit
import Foundation
import UserNotifications
import os

/// Shows the task notifications of Leaf.
///
/// Each call to ``refresh()`` does two things:
/// 1. Reads what changed in the household zone since the last call, and
///    alerts the user when another resident created or completed a task.
/// 2. Replaces the reminders of the current user's scheduled and repeating
///    tasks. See ``TaskReminderPlanner``.
///
/// Residents who joined through an invitation reach the household through the
/// shared database, where CloudKit only offers database subscriptions, which
/// can't carry an alert text. So the subscriptions stay silent, and this
/// service turns each change into a local notification.
///
/// Call ``refresh()`` when a CloudKit push arrives, when the app becomes
/// active, and after the user changes a task.
final class TaskNotificationService {
    /// The instance used by the app.
    static let shared = TaskNotificationService()

    /// Changes older than this are not announced, for example after days offline.
    private let maximumEventAge: TimeInterval = 24 * 60 * 60
    /// Above this number of events, a single summary notification is shown.
    private let maximumEventNotifications = 5

    private let repository: any TaskRepositoryProtocol
    private let households: any HouseholdRepositoryProtocol
    private let container: CKContainer
    private let center: UNUserNotificationCenter
    private let defaults: UserDefaults
    private let planner = TaskReminderPlanner()
    private let logger = Logger(subsystem: "Leaf", category: "TaskNotifications")

    private var isRefreshing = false
    private var needsAnotherRefresh = false

    /// Creates a service with the given dependencies.
    init(
        repository: any TaskRepositoryProtocol = CloudKitTaskRepository(),
        households: any HouseholdRepositoryProtocol = CloudKitHouseholdRepository(),
        container: CKContainer = .default(),
        center: UNUserNotificationCenter = .current(),
        defaults: UserDefaults = .standard
    ) {
        self.repository = repository
        self.households = households
        self.container = container
        self.center = center
        self.defaults = defaults
    }

    /// Starts ``refresh()`` without waiting for it.
    func refreshInBackground() {
        Task { await refresh() }
    }

    /// Announces new household events and updates the task reminders.
    ///
    /// When a refresh is already running, it runs once more after the current one ends.
    func refresh() async {
        if isRefreshing {
            needsAnotherRefresh = true
            return
        }

        isRefreshing = true
        defer { isRefreshing = false }

        repeat {
            needsAnotherRefresh = false
            await performRefresh()
        } while needsAnotherRefresh
    }


    private func performRefresh() async {
        do {
            let context = try await repository.householdContext()
            async let accountRead = container.userRecordID()

            guard let household = try await households.fetchHousehold(in: context) else {
                return
            }

            let timeZone = try household.timeZone
            let canNotify = await NotificationPermission.isAuthorized()
            let accountID = try await accountRead

            // The change token always advances, so events that happened while
            // notifications were off are not announced later.
            try await announceChanges(in: context, accountID: accountID, canNotify: canNotify)

            if canNotify {
                try await scheduleReminders(in: context, accountID: accountID, timeZone: timeZone)
            }
        } catch CloudKitError.cannotFindHousehold {
            await removeAllReminders()
        } catch {
            logger.error("Task notification refresh failed: \(error.localizedDescription, privacy: .public)")
        }
    }


    /// Reads the zone changes since the last saved token and announces the new ones.
    ///
    /// The first time a zone is read, the changes are only recorded, so the
    /// user isn't flooded with every task that already exists.
    private func announceChanges(
        in context: HouseholdContext,
        accountID: CKRecord.ID,
        canNotify: Bool
    ) async throws {
        let tokenKey = "householdChangeToken.\(context.zoneID.ownerName).\(context.zoneID.zoneName)"
        var token = loadToken(forKey: tokenKey)
        let isFirstRead = token == nil
        var changed: [CKRecord] = []

        do {
            var moreComing = true
            while moreComing {
                let changes = try await context.database.recordZoneChanges(
                    inZoneWith: context.zoneID,
                    since: token
                )
                for result in changes.modificationResultsByID.values {
                    if case .success(let modification) = result {
                        if !isFirstRead && canNotify {
                            changed.append(modification.record)
                        }
                    }
                }
                token = changes.changeToken
                moreComing = changes.moreComing
            }
        } catch let error as CKError where error.code == .changeTokenExpired {
            // Start over. The next read only records the current state.
            defaults.removeObject(forKey: tokenKey)
            return
        }

        if let token {
            saveToken(token, forKey: tokenKey)
        }

        guard !isFirstRead, canNotify else { return }

        let events = changed.filter { isNewEvent($0, accountID: accountID) }
        guard !events.isEmpty else { return }

        if events.count > maximumEventNotifications {
            await post(
                id: "household-event-summary-\(UUID().uuidString)",
                title: "Novidades na casa",
                body: "Há \(events.count) novidades nas tarefas da casa."
            )
            return
        }

        let tasksByID = Dictionary(
            changed.filter { $0.recordType == "Task" }.map { ($0.recordID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var missing = Set<CKRecord.ID>()

        for event in events {
            if let account = HouseholdTaskIdentity.authorAccountName(
                of: event,
                currentAccountID: accountID
            ) {
                missing.insert(
                    CKRecord.ID(
                        recordName: "resident-\(account)",
                        zoneID: context.zoneID
                    )
                )
            }

            if let reference = event["chore"] as? CKRecord.Reference,
               tasksByID[reference.recordID] == nil {
                missing.insert(reference.recordID)
            }
        }

        var lookup = tasksByID

        if !missing.isEmpty {
            let results = try? await context.database.records(
                for: Array(missing),
                desiredKeys: ["title", "name"]
            )

            for (id, result) in results ?? [:] {
                if case .success(let record) = result {
                    lookup[id] = record
                }
            }
        }

        for event in events {
            guard let author = HouseholdTaskIdentity.authorAccountName(
                of: event,
                currentAccountID: accountID
            ) else {
                continue
            }

            let authorID = CKRecord.ID(
                recordName: "resident-\(author)",
                zoneID: context.zoneID
            )

            let storedName = (lookup[authorID]?["name"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let name = storedName.flatMap { $0.isEmpty ? nil : $0 } ?? "Alguém"

            switch event.recordType {
            case "Task":
                let title = event["title"] as? String ?? "uma tarefa"

                await post(
                    id: "household-event-\(event.recordID.recordName)",
                    title: "Nova tarefa na casa",
                    body: "\(name) criou a tarefa “\(title)”."
                )

            case "Completion":
                guard let reference = event["chore"] as? CKRecord.Reference,
                      let task = lookup[reference.recordID] else {
                    continue
                }

                let title = task["title"] as? String ?? "uma tarefa"

                await post(
                    id: "household-event-\(event.recordID.recordName)",
                    title: "Tarefa concluída",
                    body: "\(name) concluiu a tarefa “\(title)”."
                )

            default:
                continue
            }
        }
    }

    /// Whether a changed record is a recent task or completion created by another resident.
    ///
    /// Edits are ignored: only records whose modification date matches their
    /// creation date count as new.
    private func isNewEvent(_ record: CKRecord, accountID: CKRecord.ID) -> Bool {
        guard record.recordType == "Task" || record.recordType == "Completion",
              let created = record.creationDate,
              Date().timeIntervalSince(created) < maximumEventAge
        else { return false }

        if let modified = record.modificationDate, modified.timeIntervalSince(created) > 5 {
            return false
        }

        guard let author = HouseholdTaskIdentity.authorAccountName(of: record, currentAccountID: accountID) else {
            return false
        }
        return author != accountID.recordName
    }


    /// Replaces the reminders of the current user's tasks.
    private func scheduleReminders(
        in context: HouseholdContext,
        accountID: CKRecord.ID,
        timeZone: TimeZone
    ) async throws {
        let now = Date()

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let startOfDay = calendar.startOfDay(for: now)

        async let taskRead = repository.listTasks(in: context)
        async let completionRead = completionRecordNames(
            since: startOfDay,
            in: context
        )

        let (loaded, completed) = try await (taskRead, completionRead)

        guard loaded.failureCount == 0 else { return }

        let tasks = loaded.tasks.filter {
            HouseholdTaskIdentity.authorAccountName(
                of: $0,
                currentAccountID: accountID
            ) == accountID.recordName
        }
        let reminders = planner.reminders(
            for: tasks,
            completedRecordNames: completed,
            now: now,
            timeZone: timeZone
        )

        await removeAllReminders()

        for reminder in reminders {
            let interval = reminder.fireDate.timeIntervalSince(now)
            guard interval > 0 else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Lembrete de tarefa"
            content.body = "Está na hora de “\(reminder.title)”."
            content.sound = .default

            let request = UNNotificationRequest(
                identifier: reminder.id,
                content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            )
            do {
                try await center.add(request)
            } catch {
                logger.error("Could not schedule reminder: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// The record names of the completions from a day onward.
    private func completionRecordNames(since start: Date, in context: HouseholdContext) async throws -> Set<String> {
        let query = CKQuery(
            recordType: "Completion",
            predicate: NSPredicate(format: "occurrenceDate >= %@", start as NSDate)
        )

        var names = Set<String>()
        var page = try await context.database.records(
            matching: query,
            inZoneWith: context.zoneID,
            desiredKeys: [],
            resultsLimit: CKQueryOperation.maximumResults
        )
        names.formUnion(page.matchResults.map { $0.0.recordName })

        while let cursor = page.queryCursor {
            page = try await context.database.records(
                continuingMatchFrom: cursor,
                desiredKeys: [],
                resultsLimit: CKQueryOperation.maximumResults
            )
            names.formUnion(page.matchResults.map { $0.0.recordName })
        }

        return names
    }

    /// Removes every pending task reminder.
    private func removeAllReminders() async {
        let pending = await center.pendingNotificationRequests()
        let ids = pending
            .map(\.identifier)
            .filter { $0.hasPrefix(TaskReminderPlanner.identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }


    /// Shows a notification right away.
    private func post(id: String, title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
        } catch {
            logger.error("Could not show notification: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func loadToken(forKey key: String) -> CKServerChangeToken? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: data)
    }

    private func saveToken(_ token: CKServerChangeToken, forKey key: String) {
        guard let data = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true) else {
            return
        }
        defaults.set(data, forKey: key)
    }
}
