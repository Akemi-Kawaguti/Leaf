//
//  CloudKitTaskRepository.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import CloudKit

struct CloudKitTaskRepository: TaskRepositoryProtocol {
    
    func createHousehold() async throws {
        let container = CKContainer.default()
        let sharedDatabase = container.sharedCloudDatabase
        let privateDatabase = container.privateCloudDatabase
        
        let sharedHouseholdZoneID = try await findHouseholdZoneID(in: sharedDatabase)
        
        if sharedHouseholdZoneID != nil {
            throw CloudKitError.alreadyParticipatesInHousehold
        }
        
        let privateHouseholdZoneID = try await findHouseholdZoneID(in: privateDatabase)
        
        if privateHouseholdZoneID != nil {
            return
        }
        
        let householdZone = CKRecordZone(zoneName: "Household")
        _ = try await privateDatabase.save(householdZone)
    }
    
    func prepareHouseholdShare() async throws -> CKShare {
        let container = CKContainer.default()
        let privateDatabase = container.privateCloudDatabase
        guard let householdZoneID = try await findHouseholdZoneID(in: privateDatabase) else {
            throw CloudKitError.cannotFindHousehold
        }
        
        let householdZone = try await privateDatabase.recordZone(for: householdZoneID)
        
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
    
    func acceptHouseholdInvitation(_ metadata: CKShare.Metadata) async throws {
        let container = CKContainer(identifier: metadata.containerIdentifier)
        
        if let currentZoneID = try await findHouseholdZoneID(in: container.sharedCloudDatabase) {
            if currentZoneID == metadata.share.recordID.zoneID {
                return
            }
            
            throw CloudKitError.alreadyParticipatesInHousehold
        }
        
        if try await findHouseholdZoneID(in: container.privateCloudDatabase) != nil {
            throw CloudKitError.alreadyOwnsHousehold
        }
        
        _ = try await container.accept(metadata)
    }
    
    func createTask(_ draft: ChoreDraft) async throws {
        let household = try await resolveHousehold()
        
        let taskID = CKRecord.ID(recordName: UUID().uuidString, zoneID: household.zoneID)
        let taskRecord = CKRecord(recordType: "Task", recordID: taskID)
        apply(draft, to: taskRecord)
        taskRecord["status"] = "pending"
        
        _ = try await household.database.save(taskRecord)
    }
    
    private func apply(_ draft: ChoreDraft, to record: CKRecord) {
        record["title"] = draft.title
        record["iconKey"] = draft.iconKey
        record["priority"] = NSNumber(value: draft.isPriority)
        record["repeatDays"] = draft.repeatDays.map(\.rawValue).sorted()
        
        if let scheduledDate = draft.scheduledDate {
            record["scheduledDate"] = scheduledDate
        } else {
            record["scheduledDate"] = nil
        }
    }
    
    func listTasks() async throws -> (tasks: [CKRecord], failureCount: Int) {
        let household = try await resolveHousehold()
        let query = CKQuery(recordType: "Task", predicate: NSPredicate(value: true))
        
        let result = try await fetchRecords(matching: query, in: household.zoneID, database: household.database)
        
        return (tasks: result.records, failureCount: result.failureCount)
    }
    
    private func fetchRecords(matching query: CKQuery, in zoneID: CKRecordZone.ID, database: CKDatabase) async throws -> (records: [CKRecord], failureCount: Int) {
        let firstPage = try await database.records(
            matching: query,
            inZoneWith: zoneID,
            desiredKeys: nil,
            resultsLimit: CKQueryOperation.maximumResults
        )
        
        var results = firstPage.matchResults
        var cursor = firstPage.queryCursor
        
        while let currentCursor = cursor {
            let nextPage = try await database.records(
                continuingMatchFrom: currentCursor,
                desiredKeys: nil,
                resultsLimit: CKQueryOperation.maximumResults
            )
            
            results.append(contentsOf: nextPage.matchResults)
            cursor = nextPage.queryCursor
        }
        
        var records: [CKRecord] = []
        var failureCount = 0
        
        for (_, result) in results {
            switch result {
            case .success(let record):
                records.append(record)
            case .failure:
                failureCount += 1
            }
        }
        
        return (records: records, failureCount: failureCount)
    }
    
    private func databaseForTask(withID taskID: CKRecord.ID) async throws -> CKDatabase {
        let household = try await resolveHousehold()

        guard taskID.zoneID == household.zoneID else {
            throw CloudKitError.taskOutsideHousehold
        }

        return household.database
    }
    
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
    
    private func completionID(for taskID: CKRecord.ID, occurrenceDate: Date, timeZone: TimeZone) -> CKRecord.ID {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        let year = calendar.component(.year, from: occurrenceDate)
        let month = calendar.component(.month, from: occurrenceDate)
        let day = calendar.component(.day, from: occurrenceDate)
        
        let recordName = "completion-\(taskID.recordName)-\(year)-\(month)-\(day)"
        
        return CKRecord.ID(recordName: recordName, zoneID: taskID.zoneID)
    }
    
    private func makeCompletion(for taskID: CKRecord.ID, occurrenceDate: Date, timeZone: TimeZone) -> CKRecord {
        let id = completionID(for: taskID, occurrenceDate: occurrenceDate, timeZone: timeZone)
        
        let completion = CKRecord(recordType: "Completion", recordID: id)
        completion["chore"] = CKRecord.Reference(recordID: taskID, action: .deleteSelf)
        completion["occurrenceDate"] = occurrenceDate
        completion["completedAt"] = Date()
        
        return completion
    }
    
    func completeTask(id: CKRecord.ID, occurrenceDate: Date, timeZone: TimeZone) async throws -> CKRecord {
        let (database, task) = try await taskForMutation(withID: id)
        
        let idForOccurrence = completionID(for: task.recordID, occurrenceDate: occurrenceDate, timeZone: timeZone)
        
        do {
            let existingCompletion = try await database.record(for: idForOccurrence)
            guard existingCompletion.recordType == "Completion" else {
                throw CloudKitError.unexpectedRecordType
            }
            return existingCompletion
        } catch let error as CKError where error.code == .unknownItem {
            // No completion exists for this occurrence yet. Create it below.
        }
        
        let completion = makeCompletion(for: task.recordID, occurrenceDate: occurrenceDate, timeZone: timeZone)
        
        do {
            return try await database.save(completion)
        } catch let error as CKError where error.code == .serverRecordChanged {
            let savedCompletion = try await database.record(for: idForOccurrence)
            
            guard savedCompletion.recordType == "Completion" else {
                throw CloudKitError.unexpectedRecordType
            }
            
            return savedCompletion
        }
    }
    
    func listCompletions(for day: Date, timeZone: TimeZone) async throws -> (completions: [CKRecord], failureCount: Int) {
        let household = try await resolveHousehold()
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        
        guard let interval = calendar.dateInterval(of: .day, for: day) else {
            throw CloudKitError.invalidDayInterval
        }
        
        let predicate = NSPredicate(format: "occurrenceDate >= %@ AND occurrenceDate < %@", interval.start as NSDate, interval.end as NSDate)
        
        let query = CKQuery(recordType: "Completion", predicate: predicate)
        
        let result = try await fetchRecords(matching: query, in: household.zoneID, database: household.database)
        
        return (completions: result.records, failureCount: result.failureCount)
    }
    
    func editTask(id: CKRecord.ID, using draft: ChoreDraft) async throws -> CKRecord {
        let (database, task) = try await taskForMutation(withID: id)
        apply(draft, to: task)
        
        return try await database.save(task)
    }
    
    func deleteTask(id: CKRecord.ID) async throws -> CKRecord.ID {
        let (database, task) = try await taskForMutation(withID: id)
        return try await database.deleteRecord(withID: task.recordID)
    }
    
    private func registerSubscription(in database: CKDatabase, id: String) async throws {
        
        let exists = try await database.allSubscriptions()
        
        if exists.contains(where: { $0.subscriptionID == id }) {
            return
        }
        
        let subscription = CKDatabaseSubscription(subscriptionID: id)
        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        subscription.notificationInfo = notificationInfo
        
        _ = try await database.save(subscription)
    }
    
    func registerHouseholdSubscriptions() async throws {
        let container = CKContainer.default()
        
        try await registerSubscription(in: container.privateCloudDatabase, id: "household-private-changes")
        try await registerSubscription(in: container.sharedCloudDatabase, id: "household-shared-changes")
    }
    
    private func findHouseholdZoneID(in database: CKDatabase) async throws -> CKRecordZone.ID? {
        let zones = try await database.allRecordZones()
        let residence = zones.first { zone in
            zone.zoneID.zoneName == "Household"
        }
        
        return residence?.zoneID
    }
    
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
}
