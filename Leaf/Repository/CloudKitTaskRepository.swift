//
//  CloudKitTaskRepository.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import CloudKit

/// Manages household sharing, tasks, and task completions in CloudKit.
///
/// Each account can own or participate in one household. The owner accesses
/// the household zone through the private database. Invited residents access
/// the same zone through their shared database after accepting the invitation.
struct CloudKitTaskRepository: TaskRepositoryProtocol {
    
    private let readContext: HouseholdContext?

    /// Creates the repository.
    ///
    /// - Parameter readContext: A fixed household to read from. Pass `nil` to find the household of the signed-in account.
    init(readContext: HouseholdContext? = nil) {
        self.readContext = readContext
    }
    
    /// Creates the household zone for the signed-in account.
    ///
    /// - Throws: ``CloudKitError/alreadyParticipatesInHousehold`` or ``CloudKitError/alreadyOwnsHousehold`` if the account already has a household.
    func createHousehold() async throws {
        let container = CKContainer.default()
        
        try await createHousehold(
            lookupZone: { scope in
                let database = container.database(with: scope)
                return try await findHouseholdZoneID(in: database)
            },
            saveZone: { zone in
                _ = try await container.privateCloudDatabase.save(zone)
            }
        )
    }
    
    /// Applies the one-household rule using the supplied lookup and save operations.
    ///
    /// - Parameters:
    ///   - lookupZone: Looks up the household zone in the requested database
    ///     scope. Returns `nil` when the user has no household in that scope.
    ///   - saveZone: Saves the new household zone. Called only when both the
    ///     shared and private lookups return `nil`.
    /// - Throws: `CloudKitError.alreadyParticipatesInHousehold` if the shared
    ///   lookup finds a household, or an error from either supplied operation.
    func createHousehold(
        lookupZone: (CKDatabase.Scope) async throws -> CKRecordZone.ID?,
        saveZone: (CKRecordZone) async throws -> Void
    ) async throws {
        if try await lookupZone(.shared) != nil {
            throw CloudKitError.alreadyParticipatesInHousehold
        }
        
        if try await lookupZone(.private) != nil {
            return
        }
        
        try await saveZone(CKRecordZone(zoneName: "Household"))
    }
    
    /// Returns the zone share that is used to invite people, creating it if needed.
    func prepareHouseholdShare() async throws -> CKShare {
        let container = CKContainer.default()
        let privateDatabase = container.privateCloudDatabase

        let zoneID = CKRecordZone.ID(zoneName: "Household",ownerName: CKCurrentUserDefaultName)

        let householdZone: CKRecordZone
        do {
            householdZone = try await privateDatabase.recordZone(for: zoneID)
        } catch let error as CKError
            where error.code == .zoneNotFound || error.code == .unknownItem {
            throw CloudKitError.cannotFindHousehold
        }

        let householdZoneID = householdZone.zoneID
        
        if let sharedReference = householdZone.share {
            let sharedRecord = try await privateDatabase.record(for: sharedReference.recordID)
            
            guard let existingShare = sharedRecord as? CKShare else {
                throw CloudKitError.unexpectedRecordType
            }
            
            return existingShare
        }
        
        let newShare = CKShare(recordZoneID: householdZoneID)
        let savedRecord = try await privateDatabase.save(newShare)
        
        guard let share = savedRecord as? CKShare else {
            throw CloudKitError.unexpectedRecordType
        }
        
        return share
    }
    
    /// Accepts an invitation to join another account's household.
    ///
    /// - Parameter metadata: The metadata of the share that the user opened.
    /// - Throws: ``CloudKitError/alreadyOwnsHousehold`` or ``CloudKitError/alreadyParticipatesInHousehold`` if the account already has a household.
    func acceptHouseholdInvitation(_ metadata: CKShare.Metadata) async throws {
        let container = CKContainer(identifier: metadata.containerIdentifier)

        async let ownedZone = findHouseholdZoneID(
            in: container.privateCloudDatabase
        )

        if let currentZone = try await findHouseholdZoneID(
            in: container.sharedCloudDatabase
        ) {
            if currentZone == metadata.share.recordID.zoneID {
                return
            }

            throw CloudKitError.alreadyParticipatesInHousehold
        }

        if try await ownedZone != nil {
            throw CloudKitError.alreadyOwnsHousehold
        }

        _ = try await container.accept(metadata)
    }
    
<<<<<<< HEAD
    /// Creates a task in the household from a draft.
    ///
    /// - Parameter draft: The title, icon and schedule of the new task.
    func createTask(_ draft: ChoreDraft) async throws {
=======
    @discardableResult
    func createTask(_ draft: ChoreDraft) async throws -> CKRecord {
>>>>>>> dev
        let household = try await resolveHousehold()
        let taskID = CKRecord.ID(
            recordName: UUID().uuidString,
            zoneID: household.zoneID
        )

        let record = makeTaskRecord(from: draft, id: taskID)
        return try await household.database.save(record)
    }

    /// Builds an unsaved, pending task record from a draft.
    ///
    /// - Parameters:
    ///   - draft: The user-entered task fields.
    ///   - id: The record identifier, including the destination household zone.
    /// - Returns: A new `Task` record ready to save.
    func makeTaskRecord(from draft: ChoreDraft, id: CKRecord.ID) -> CKRecord {
        let record = CKRecord(recordType: "Task", recordID: id)
        apply(draft, to: record)
        record["status"] = "pending"
        return record
    }
    
    /// Copies the editable draft fields into the task record in memory.
    /// A `nil` scheduled date clears any date already stored on the record.
    private func apply(_ draft: ChoreDraft, to record: CKRecord) {
        record["title"] = draft.title
        record["iconKey"] = draft.iconKey
        record["repeatDays"] = draft.repeatDays.map(\.rawValue).sorted()

        if let scheduledDate = draft.scheduledDate {
            record["scheduledDate"] = scheduledDate
        } else {
            record["scheduledDate"] = nil
        }
    }
    
    /// Lists every task of the household.
    ///
    /// - Returns: The task records and how many records could not be read.
    func listTasks() async throws -> (tasks: [CKRecord], failureCount: Int) {
        let household = try await readHousehold()
        let query = CKQuery(recordType: "Task", predicate: NSPredicate(value: true))
        
        let result = try await fetchRecords(matching: query, in: household.zoneID, database: household.database)
        
        return (tasks: result.records, failureCount: result.failureCount)
    }
    
    /// Lists every task of the household in a given zone.
    ///
    /// - Parameter context: The database and zone to read.
    func listTasks(in context: HouseholdContext) async throws -> (tasks: [CKRecord], failureCount: Int) {
        try await CloudKitTaskRepository(readContext: context).listTasks()
    }
    
    /// Builds the weekly report: tasks and completions for each day of the ISO week that contains `selectedDay`, plus totals by task author.
    ///
    /// - Parameters:
    ///   - selectedDay: Any day of the week.
    ///   - timeZone: The household time zone, which decides where each day starts.
    ///   - currentAccountID: The signed-in account, used to name the author of its tasks.
    func weeklyReport(containing selectedDay: Date, timeZone: TimeZone, currentAccountID: CKRecord.ID) async throws -> HouseholdWeeklyReport {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone

        guard let week = calendar.dateInterval(of: .weekOfYear, for: selectedDay) else {
            throw CloudKitError.invalidDayInterval
        }

        let household = try await readHousehold()

        async let taskFetch = fetchRecords(
            matching: CKQuery(
                recordType: "Task",
                predicate: NSPredicate(value: true)
            ),
            in: household.zoneID,
            database: household.database,
            desiredKeys: ["scheduledDate", "repeatDays"]
        )

        async let completionFetch = fetchRecords(
            matching: CKQuery(
                recordType: "Completion",
                predicate: NSPredicate(
                    format: "occurrenceDate >= %@ AND occurrenceDate < %@",
                    week.start as NSDate,
                    week.end as NSDate
                )
            ),
            in: household.zoneID,
            database: household.database,
            desiredKeys: ["chore", "occurrenceDate"]
        )

        let (tasks, completions) = try await (taskFetch, completionFetch)
        try Task.checkCancellation()

        let unscheduledIDs = Set(
            tasks.records.filter { isUnscheduled($0) }.map(\.recordID)
        )

        let history = try await unscheduledCompletionHistory(
            for: Array(unscheduledIDs),
            before: week.end,
            in: household.zoneID,
            database: household.database
        )

        var failureCount = tasks.failureCount
            + completions.failureCount
            + history.failureCount

        var completedByDay: [Date: Set<CKRecord.ID>] = [:]

        for completion in completions.records {
            guard let reference = completion["chore"] as? CKRecord.Reference,
                  let occurrence = completion["occurrenceDate"] as? Date else {
                failureCount += 1
                continue
            }

            let day = calendar.startOfDay(for: occurrence)
            completedByDay[day, default: []].insert(reference.recordID)
        }

        var days: [DailyTaskProgress] = []
        var byAccountName: [String: TaskProgress] = [:]
        var countedUnscheduled = Set<CKRecord.ID>()
        var countedUnscheduledCompletions = Set<CKRecord.ID>()

        for offset in 0..<7 {
            try Task.checkCancellation()

            guard let day = calendar.date(byAdding: .day, value: offset, to: week.start),
                  let nextDay = calendar.date(byAdding: .day, value: 1, to: day) else {
                throw CloudKitError.invalidDayInterval
            }

            let completedIDs = completedByDay[day] ?? []
            var daily = TaskProgress()

            for task in tasks.records {
                let id = task.recordID
                let completed = completedIDs.contains(id)
                let unscheduled = unscheduledIDs.contains(id)

                // Uma conclusão feita fora do dia previsto também conta no relatório.
                if !completed {
                    guard occurs(task, on: day, timeZone: timeZone) else { continue }

                    if unscheduled {
                        guard !history.uncertainIDs.contains(id) else { continue }

                        if let completedAt = history.firstCompletion[id],
                           completedAt < nextDay {
                            continue
                        }
                    } else if completions.failureCount > 0 {
                        // Uma página parcial pode ter omitido a conclusão da tarefa.
                        continue
                    }
                }

                daily.total += 1
                if completed {
                    daily.completed += 1
                }

                guard let account = HouseholdTaskIdentity.authorAccountName(
                    of: task,
                    currentAccountID: currentAccountID
                ) else {
                    failureCount += 1
                    continue
                }

                if !unscheduled || countedUnscheduled.insert(id).inserted {
                    byAccountName[account, default: TaskProgress()].total += 1
                }

                if completed {
                    if !unscheduled || countedUnscheduledCompletions.insert(id).inserted {
                        byAccountName[account, default: TaskProgress()].completed += 1
                    }
                }
            }

            days.append(DailyTaskProgress(day: day, progress: daily))
        }

        return HouseholdWeeklyReport(
            days: days,
            byAccountName: byAccountName,
            failureCount: failureCount
        )
    }

    private func unscheduledCompletionHistory(for taskIDs: [CKRecord.ID], before cutoff: Date, in zoneID: CKRecordZone.ID, database: CKDatabase) async throws -> (firstCompletion: [CKRecord.ID: Date], uncertainIDs: Set<CKRecord.ID>, failureCount: Int) {
        var firstCompletion: [CKRecord.ID: Date] = [:]
        var uncertainIDs = Set<CKRecord.ID>()
        var failureCount = 0

        for start in stride(from: 0, to: taskIDs.count, by: 50) {
            try Task.checkCancellation()

            let end = min(start + 50, taskIDs.count)
            let batch = taskIDs[start..<end]
            let references = batch.map {
                CKRecord.Reference(recordID: $0, action: .none)
            }

            let result = try await fetchRecords(
                matching: CKQuery(
                    recordType: "Completion",
                    predicate: NSPredicate(
                        format: "chore IN %@ AND completedAt < %@",
                        references as NSArray,
                        cutoff as NSDate
                    )
                ),
                in: zoneID,
                database: database,
                desiredKeys: ["chore", "completedAt"]
            )

            failureCount += result.failureCount

            if result.failureCount > 0 {
                uncertainIDs.formUnion(batch)
            }

            for completion in result.records {
                guard let reference = completion["chore"] as? CKRecord.Reference,
                      let date = completion["completedAt"] as? Date else {
                    failureCount += 1
                    uncertainIDs.formUnion(batch)
                    continue
                }

                let id = reference.recordID
                firstCompletion[id] = min(firstCompletion[id] ?? date, date)
            }
        }

        return (firstCompletion, uncertainIDs, failureCount)
    }
    
    /// Lists the pending and the completed tasks of a day in one call.
    func listTaskOverview(on day: Date, timeZone: TimeZone) async throws -> (pending: [CKRecord], completed: [CKRecord], failureCount: Int) {
        let household = try await readHousehold()

        let tasks = try await fetchRecords(
            matching: CKQuery(
                recordType: "Task",
                predicate: NSPredicate(value: true)
            ),
            in: household.zoneID,
            database: household.database
        )

        let singleTasks = tasks.records.filter { task in
            let days = task["repeatDays"] as? [String] ?? []
            return days.isEmpty
        }

        async let singleRead = completionIDsForSingleTasks(
            singleTasks,
            in: household
        )

        let today: (taskIDs: Set<CKRecord.ID>, failureCount: Int)
        if singleTasks.count == tasks.records.count {
            today = ([], 0)
        } else {
            today = try await completedTaskIDs(
                for: day,
                timeZone: timeZone,
                in: household
            )
        }

        let single = try await singleRead
        try Task.checkCancellation()

        var pending: [CKRecord] = []
        var completed: [CKRecord] = []

        for task in tasks.records {
            let days = task["repeatDays"] as? [String] ?? []

            if days.isEmpty {
                if single.done.contains(task.recordID) {
                    completed.append(task)
                } else if !single.unknown.contains(task.recordID) {
                    pending.append(task)
                }
            } else if today.taskIDs.contains(task.recordID) {
                completed.append(task)
            } else if today.failureCount == 0 {
                pending.append(task)
            }
        }

        return (
            pending,
            completed,
            tasks.failureCount + today.failureCount + single.failures
        )
    }
    
    private func completionIDsForSingleTasks(_ tasks: [CKRecord], in household: (database: CKDatabase, zoneID: CKRecordZone.ID)) async throws -> (done: Set<CKRecord.ID>, unknown: Set<CKRecord.ID>, failures: Int) {
        var done = Set<CKRecord.ID>()
        var unknown = Set<CKRecord.ID>()
        var failures = 0

        for start in stride(from: 0, to: tasks.count, by: 50) {
            try Task.checkCancellation()

            let end = min(start + 50, tasks.count)
            let batch = tasks[start..<end]
            let references = batch.map {
                CKRecord.Reference(recordID: $0.recordID, action: .none)
            }

            let result = try await fetchRecords(
                matching: CKQuery(
                    recordType: "Completion",
                    predicate: NSPredicate(
                        format: "chore IN %@",
                        references as NSArray
                    )
                ),
                in: household.zoneID,
                database: household.database,
                desiredKeys: ["chore", "occurrenceDate"]
            )

            var batchFailures = result.failureCount

            for record in result.records {
                if let chore = record["chore"] as? CKRecord.Reference,
                   record["occurrenceDate"] is Date {
                    done.insert(chore.recordID)
                } else {
                    batchFailures += 1
                }
            }

            if batchFailures > 0 {
                unknown.formUnion(batch.map(\.recordID))
            }

            failures += batchFailures
        }

        return (done, unknown, failures)
    }
    
    /// Lists the tasks that are pending on a day.
    ///
    /// Scheduled and repeating tasks are checked against that day. An unscheduled task is pending from its creation day until it is completed.
    func listPendingTasks(for day: Date, timeZone: TimeZone) async throws -> (tasks: [CKRecord], failureCount: Int) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        guard let interval = calendar.dateInterval(of: .day, for: day) else {
            throw CloudKitError.invalidDayInterval
        }
        
        let household = try await readHousehold()
        let query = CKQuery(recordType: "Task", predicate: NSPredicate(value: true))
        let result = try await fetchRecords(matching: query, in: household.zoneID, database: household.database)
        
        let candidates = result.records.filter {
            occurs($0, on: day, timeZone: timeZone)
        }
        
        var pending: [CKRecord] = []
        var failureCount = result.failureCount
        
        let scheduled = candidates.filter { !isUnscheduled($0) }
        if !scheduled.isEmpty {
            let completed = try await completedTaskIDs(for: day, timeZone: timeZone, in: household)
            failureCount += completed.failureCount
            
            if completed.failureCount == 0 {
                pending.append(contentsOf: scheduled.filter {
                    !completed.taskIDs.contains($0.recordID)
                })
            }
        }
        
        let unscheduledTasks = candidates.filter {isUnscheduled($0)}
        let batchSize = 50
        
        for start in stride(from: 0, to: unscheduledTasks.count, by: batchSize) {
            let end = min(start + batchSize, unscheduledTasks.count)
            let batch = unscheduledTasks[start..<end]
            
            let completed = try await completedUnscheduledTaskIDs(
                for: batch.map(\.recordID),
                before: interval.end,
                in: household.zoneID,
                database: household.database
            )
            
            failureCount += completed.failureCount
            guard completed.failureCount == 0 else { continue }
            
            let pendingTasks = batch.filter { !completed.taskIDs.contains($0.recordID) }
            pending.append(contentsOf: pendingTasks)
        }
        
        return (tasks: pending, failureCount: failureCount)
    }
    
    /// Lists the tasks that were completed on a day.
    func listCompletedTasks(for day: Date, timeZone: TimeZone) async throws -> (tasks: [CKRecord], failureCount: Int) {
        let household = try await readHousehold()
        let completed = try await completedTaskIDs(for: day, timeZone: timeZone, in: household)
        
        guard !completed.taskIDs.isEmpty else {
            return (tasks: [], failureCount: completed.failureCount)
        }
        
        let taskIDs = Array(completed.taskIDs)
        let batchSize = 50
        
        var tasks: [CKRecord] = []
        var failureCount = completed.failureCount
        
        for start in stride(from: 0, to: taskIDs.count, by: batchSize) {
            let end = min(start + batchSize, taskIDs.count)
            let batch = Array(taskIDs[start..<end])
            
            let results = try await household.database.records(for: batch, desiredKeys: nil)
            
            for result in results.values {
                switch result {
                case .success(let task) where task.recordType == "Task":
                    tasks.append(task)
                case .success, .failure:
                    failureCount += 1
                }
            }
        }
        
        return (tasks: tasks, failureCount: failureCount)
    }
    
    /// Fetches all pages of a query and collects the records that load successfully.
    ///
    /// - Parameters:
    ///   - query: The record type and conditions to match.
    ///   - zoneID: The zone in which to run the query.
    ///   - database: The database through which the user accesses the zone.
    ///   - desiredKeys: Fields to fetch on every page. Use `nil` for all fields or an empty array for system fields only.
    /// - Returns: The successfully loaded records and the number of individual record results that failed across all pages.
    /// - Throws: A CloudKit error if a page request fails. In that case, the method propagates the error instead of returning a partial result.
    private func fetchRecords(
        matching query: CKQuery,
        in zoneID: CKRecordZone.ID,
        database: CKDatabase,
        desiredKeys: [CKRecord.FieldKey]? = nil
    ) async throws -> (records: [CKRecord], failureCount: Int) {
        
        var page = try await database.records(
            matching: query,
            inZoneWith: zoneID,
            desiredKeys: desiredKeys,
            resultsLimit: CKQueryOperation.maximumResults
        )
        
        var records: [CKRecord] = []
        var failureCount = 0
        
        while true {
            for(_, result) in page.matchResults {
                switch result {
                case .success(let record):
                    records.append(record)
                case .failure:
                    failureCount += 1
                }
            }
            
            guard let cursor = page.queryCursor else {
                break
            }
            
            try Task.checkCancellation()
            
            page = try await database.records(
                continuingMatchFrom: cursor,
                desiredKeys: desiredKeys,
                resultsLimit: CKQueryOperation.maximumResults
            )
        }
        
        return (records: records, failureCount: failureCount)
    }
    
    /// Resolves the household database and checks that the supplied ID belongs
    /// to the household zone. The task record itself is not fetched.
    ///
    /// - Parameter taskID: The record identifier whose zone must match the household.
    /// - Returns: The database associated with the current household.
    /// - Throws: `CloudKitError.taskOutsideHousehold` if the zones differ, or an error from resolving the household.
    private func databaseForTask(withID taskID: CKRecord.ID) async throws -> CKDatabase {
        let household = try await resolveHousehold()

        guard taskID.zoneID == household.zoneID else {
            throw CloudKitError.taskOutsideHousehold
        }

        return household.database
    }
    
    /// Fetches a household task and verifies that the current user created it.
    ///
    /// - Parameter taskID: The identifier of the task to edit, complete, or delete.
    /// - Returns: The fetched task and the database to use for the mutation.
    /// - Throws: `CloudKitError.unexpectedRecordType` if the record is not a task,
    ///   or `CloudKitError.taskCreatorRequired` if its creator is missing or differs from the current user.
    ///   Household and CloudKit lookup errors also propagate.
    private func taskForMutation(withID taskID: CKRecord.ID) async throws -> (database: CKDatabase, task: CKRecord) {
        let database = try await databaseForTask(withID: taskID)
        let task = try await database.record(for: taskID)

        guard task.recordType == "Task" else {
            throw CloudKitError.unexpectedRecordType
        }

        guard let creatorID = task.creatorUserRecordID else {
            throw CloudKitError.taskCreatorRequired
        }
        
        if creatorID.recordName != CKCurrentUserDefaultName {
            let currentUserID = try await CKContainer.default().userRecordID()
            
            guard currentUserID == creatorID else {
                throw CloudKitError.taskCreatorRequired
            }
        }
        
        return (database: database, task: task)
    }
    
    /// Builds a stable completion identifier in the task's zone.
    ///
    /// An unscheduled task uses the same identifier for every completion attempt.
    /// A scheduled or repeating task uses one identifier per occurrence day, calculated in the supplied time zone.
    private func completionID(for task: CKRecord, occurrenceDate: Date, timeZone: TimeZone) -> CKRecord.ID {
        
        let taskID = task.recordID
        
        if isUnscheduled(task) {
            return CKRecord.ID(recordName: "completion-\(taskID.recordName)-once", zoneID: taskID.zoneID)
        }
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        let year = calendar.component(.year, from: occurrenceDate)
        let month = calendar.component(.month, from: occurrenceDate)
        let day = calendar.component(.day, from: occurrenceDate)
        
        let recordName = "completion-\(taskID.recordName)-\(year)-\(month)-\(day)"
        
        return CKRecord.ID(recordName: recordName, zoneID: taskID.zoneID)
    }
    
    /// Builds an unsaved completion record linked to its task.
    ///
    /// - Parameters:
    ///   - id: The completion identifier for this occurrence.
    ///   - taskID: The task to reference. Deleting it also deletes the linked completion.
    ///   - occurrenceDate: The occurrence being marked complete. The record stores this value in `occurrenceDate` and the current time in `completedAt`.
    private func makeCompletion(id: CKRecord.ID, for taskID: CKRecord.ID, occurrenceDate: Date) -> CKRecord {
        let completion = CKRecord(recordType: "Completion", recordID: id)
        completion["chore"] = CKRecord.Reference(recordID: taskID, action: .deleteSelf)
        completion["occurrenceDate"] = occurrenceDate
        completion["completedAt"] = Date()
        
        return completion
    }
    
    /// Marks a task occurrence as completed and returns the `Completion` record.
    ///
    /// Completing the same occurrence twice returns the existing record.
    func completeTask(id: CKRecord.ID, occurrenceDate: Date, timeZone: TimeZone) async throws -> CKRecord {
        let (database, task) = try await taskForMutation(withID: id)
        
        let idForOccurrence = completionID(for: task, occurrenceDate: occurrenceDate, timeZone: timeZone)
        
        do {
            let existingCompletion = try await database.record(for: idForOccurrence)
            guard existingCompletion.recordType == "Completion" else {
                throw CloudKitError.unexpectedRecordType
            }
            return existingCompletion
        } catch let error as CKError where error.code == .unknownItem {
            // No completion exists for this occurrence yet. Create it below.
        }
        
        let completion = makeCompletion(
            id: idForOccurrence,
            for: task.recordID,
            occurrenceDate: occurrenceDate
        )
        
        do {
            return try await database.save(completion)
        } catch let error as CKError where error.code == .serverRecordChanged {
            let savedCompletion: CKRecord

            if let server = error.serverRecord, server.recordID == idForOccurrence {
                savedCompletion = server
            } else {
                savedCompletion = try await database.record(for: idForOccurrence)
            }
            
            guard savedCompletion.recordType == "Completion" else {
                throw CloudKitError.unexpectedRecordType
            }
            
            return savedCompletion
        }
    }
    
    /// Lists completion records whose occurrence date falls on the requested day.
    ///
    /// - Parameters:
    ///   - day: A date within the occurrence day to query.
    ///   - timeZone: The time zone used to determine the day's boundaries.
    /// - Returns: The completion records retrieved successfully and the number
    ///   of individual records that failed to load.
    /// - Throws: `CloudKitError.invalidDayInterval` if the day interval cannot be determined,
    ///   `CloudKitError.cannotFindHousehold` if the household cannot be retrieved, or the query fails.
    private func listCompletions(
        for day: Date,
        timeZone: TimeZone,
        in household: (database: CKDatabase, zoneID: CKRecordZone.ID),
        desiredKeys: [CKRecord.FieldKey]? = nil
    ) async throws -> (completions: [CKRecord], failureCount: Int) {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        guard let interval = calendar.dateInterval(of: .day, for: day) else {
            throw CloudKitError.invalidDayInterval
        }
        
        let predicate = NSPredicate(
            format: "occurrenceDate >= %@ AND occurrenceDate < %@",
            interval.start as NSDate,
            interval.end as NSDate
        )
        
        let query = CKQuery(recordType: "Completion", predicate: predicate)
        
        let result = try await fetchRecords(
            matching: query,
            in: household.zoneID,
            database: household.database,
            desiredKeys: desiredKeys
        )
        
        return (completions: result.records, failureCount: result.failureCount)
    }
    
    /// Reads the task identifier from a completion's `chore` reference.
    ///
    /// - Throws: `CloudKitError.missingChoreReference` if the field is absent
    ///   or does not contain a record reference.
    private func completedTaskID(from completion: CKRecord) throws -> CKRecord.ID {
        guard let reference = completion["chore"] as? CKRecord.Reference else {
            throw CloudKitError.missingChoreReference
        }
        
        return reference.recordID
    }
    
    /// Collects the distinct task identifiers referenced by a day's completions.
    ///
    /// - Parameters:
    ///   - day: A date within the occurrence day to query.
    ///   - timeZone: The time zone used to determine the day's boundaries.
    /// - Returns: The referenced task identifiers and a failure count that
    ///   includes unreadable completions and missing task references.
    /// - Throws: `CloudKitError.invalidDayInterval` if the day interval cannot be determined,
    ///   `CloudKitError.missingChoreReference` if the completed chore reference cannot be found, or the query fails.
    private func completedTaskIDs(
        for day: Date,
        timeZone: TimeZone,
        in household: (database: CKDatabase, zoneID: CKRecordZone.ID)
    ) async throws -> (taskIDs: Set<CKRecord.ID>, failureCount: Int) {
        
        let result = try await listCompletions(for: day, timeZone: timeZone, in: household, desiredKeys: ["chore"])
        var taskIDs = Set<CKRecord.ID>()
        var failureCount = result.failureCount
        
        for completion in result.completions {
            do {
                let taskID = try completedTaskID(from: completion)
                taskIDs.insert(taskID)
            } catch CloudKitError.missingChoreReference {
                failureCount += 1
            }
        }
        
        return (taskIDs: taskIDs, failureCount: failureCount)
    }
    
    /// Returns the Leaf weekday for the given instant in the supplied time zone, using the Gregorian calendar.
    private func weekday(for day: Date, timeZone: TimeZone) -> WeekDay {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        let weekdayNumber = calendar.component(.weekday, from: day)
        
        switch weekdayNumber {
        case 1: return WeekDay.sunday
        case 2: return WeekDay.monday
        case 3: return WeekDay.tuesday
        case 4: return WeekDay.wednesday
        case 5: return WeekDay.thursday
        case 6: return WeekDay.friday
        case 7: return WeekDay.saturday
        default: preconditionFailure("Gregorian weekday must be between 1 and 7")
        }
    }
    
    /// Returns whether the task's stored repeat days include the given weekday.
    private func repeats(_ task: CKRecord, on weekday: WeekDay) -> Bool {
        let repeatDays = task["repeatDays"] as? [String] ?? []
        return repeatDays.contains(weekday.rawValue)
    }
    
    /// Returns whether the task's explicit scheduled date falls on the given calendar day in the supplied time zone.
    private func isScheduled(_ task: CKRecord, on day: Date, timeZone: TimeZone) -> Bool {
        guard let scheduledDate = task["scheduledDate"] as? Date else {
            return false
        }
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        return calendar.isDate(scheduledDate, inSameDayAs: day)
    }
    
    /// Returns whether the task has neither a scheduled date nor any repeat days.
    private func isUnscheduled(_ task: CKRecord) -> Bool {
        let repeatDays = task["repeatDays"] as? [String] ?? []
        return task["scheduledDate"] == nil && repeatDays.isEmpty
    }
    
    /// Finds which unscheduled tasks in a batch were completed before a cutoff.
    ///
    /// - Parameters:
    ///   - taskIDs: The task identifiers to check. An empty batch returns
    ///     immediately with no matches or failures.
    ///   - endOfDay: The exclusive upper bound for the stored `completedAt` value.
    ///   - zoneID: The household zone containing the completion records.
    ///   - database: The database through which the user accesses that zone.
    /// - Returns: Distinct task identifiers and a failure count covering unreadable
    ///   records and missing task references.
    /// - Throws: A CloudKit error if the completion query fails.
    private func completedUnscheduledTaskIDs(
        for taskIDs: [CKRecord.ID],
        before endOfDay: Date,
        in zoneID: CKRecordZone.ID,
        database: CKDatabase
    ) async throws -> (taskIDs: Set<CKRecord.ID>, failureCount: Int) {
        
        guard !taskIDs.isEmpty else {
            return (taskIDs: [], failureCount: 0)
        }
        
        let references = taskIDs.map { taskID in
            CKRecord.Reference(recordID: taskID, action: .none)
        }
        
        let predicate = NSPredicate(
            format: "chore IN %@ AND completedAt < %@",
            references as NSArray,
            endOfDay as NSDate
        )
        
        let query = CKQuery(recordType: "Completion", predicate: predicate)
        let result = try await fetchRecords(
            matching: query,
            in: zoneID,
            database: database,
            desiredKeys: ["chore"]
        )
        
        var completedIDs = Set<CKRecord.ID>()
        var failureCount = result.failureCount
        
        for completion in result.records {
            do {
                let taskID = try completedTaskID(from: completion)
                completedIDs.insert(taskID)
            } catch CloudKitError.missingChoreReference {
                failureCount += 1
            }
        }
        
        return (taskIDs: completedIDs, failureCount: failureCount)
    }
    
    /// Determines whether the task belongs on the household schedule for a day.
    ///
    /// A task occurs on its explicit scheduled date. It also occurs on matching
    /// repeat days, starting on the scheduled date when one is present.
    /// An unscheduled task occurs from its creation day onward, provided its
    /// creation date is available.
    ///
    /// The caller checks completion history separately to determine whether
    /// the task is still pending on that day.
    private func occurs(_ task: CKRecord, on day: Date, timeZone: TimeZone) -> Bool {
        if isScheduled(task, on: day, timeZone: timeZone) {
            return true
        }
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        if isUnscheduled(task) {
            guard let creationDate = task.creationDate else {
                return false
            }
            
            return calendar.compare(day, to: creationDate, toGranularity: .day) != .orderedAscending
        }
        
        if let firstDate = task["scheduledDate"] as? Date,
            calendar.compare(day, to: firstDate, toGranularity: .day) == .orderedAscending {
            return false
        }
        
        let selectedWeekday = weekday(for: day, timeZone: timeZone)
        return repeats(task, on: selectedWeekday)
    }
    
    /// Changes a task with the values of a draft.
    func editTask(id: CKRecord.ID, using draft: ChoreDraft) async throws {
        let (database, task) = try await taskForMutation(withID: id)
        apply(draft, to: task)
        
        _ = try await database.save(task)
    }
    
    /// Deletes a task and returns its record ID.
    func deleteTask(id: CKRecord.ID) async throws -> CKRecord.ID {
        let (database, task) = try await taskForMutation(withID: id)
        return try await database.deleteRecord(withID: task.recordID)
    }
    
    /// Registers for background change notifications from the supplied database.
    ///
    /// If a subscription with this identifier already exists, the method returns without modifying it.
    ///
    /// - Parameters:
    ///   - database: The private or shared database to observe.
    ///   - id: The stable subscription identifier used to recognize its notifications.
    /// - Throws: A CloudKit error if fetching or saving subscriptions fails.
    private func registerSubscription(in database: CKDatabase,id: String) async throws {
        do {
            _ = try await database.subscription(for: id)
            return
        } catch let error as CKError where error.code == .unknownItem {
            // Primeira inscrição deste banco.
        }

        let subscription = CKDatabaseSubscription(subscriptionID: id)
        let info = CKSubscription.NotificationInfo()
        info.shouldSendContentAvailable = true
        subscription.notificationInfo = info

        _ = try await database.save(subscription)
    }

    /// Subscribes to changes of the private and shared household databases, so the app is notified when another member changes data.
    func registerHouseholdSubscriptions() async throws {
        let container = CKContainer.default()

        async let owner: Void = registerSubscription(
            in: container.privateCloudDatabase,
            id: "household-private-changes"
        )

        async let participant: Void = registerSubscription(
            in: container.sharedCloudDatabase,
            id: "household-shared-changes"
        )

        _ = try await (owner, participant)
    }
    
    /// Finds the zone named `Household` in the supplied database.
    ///
    /// - Returns: The full zone identifier, including its owner, or `nil` if the
    ///   database contains no matching zone.
    /// - Throws: A CloudKit error if the zones cannot be fetched.
    private func findHouseholdZoneID(in database: CKDatabase) async throws -> CKRecordZone.ID? {
        let zones = try await database.allRecordZones()
        let residence = zones.first { zone in
            zone.zoneID.zoneName == "Household"
        }
        
        return residence?.zoneID
    }
    
    /// Locates the current user's household and the database used to access it.
    ///
    /// Looks in the shared database first for a household the user joined, then
    /// in the private database for a household the user owns.
    ///
    /// - Returns: The database and zone identifier to use together for household operations.
    /// - Throws: `CloudKitError.cannotFindHousehold` if neither database contains
    ///   a household, or a CloudKit error if a lookup fails.
    private func resolveHousehold() async throws -> (database: CKDatabase, zoneID: CKRecordZone.ID) {
        let container = CKContainer.default()
        let sharedDatabase = container.sharedCloudDatabase
        let privateDatabase = container.privateCloudDatabase
        
        if let zoneID = try await findHouseholdZoneID(in: sharedDatabase) {
            return (database: sharedDatabase, zoneID: zoneID)
        }
        
        if let zoneID = try await findHouseholdZoneID(in: privateDatabase) {
            return (database: privateDatabase, zoneID: zoneID)
        }
        
        throw CloudKitError.cannotFindHousehold
    }
    
    /// The database and zone of the signed-in account's household.
    func householdContext() async throws -> HouseholdContext {
        let household = try await resolveHousehold()
        
        return HouseholdContext(database: household.database, zoneID: household.zoneID)
    }

    private func readHousehold() async throws -> (database: CKDatabase,zoneID: CKRecordZone.ID) {
        if let readContext {
            return (readContext.database, readContext.zoneID)
        }

        return try await resolveHousehold()
    }
}
