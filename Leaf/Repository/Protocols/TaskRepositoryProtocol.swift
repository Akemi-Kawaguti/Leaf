//
//  TaskRepositoryProtocol.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import CloudKit

protocol TaskRepositoryProtocol {
    func createTask(_ draft: ChoreDraft) async throws
    func createHousehold() async throws
    func prepareHouseholdShare() async throws -> CKShare
    func acceptHouseholdInvitation(_ metadata: CKShare.Metadata) async throws
    func listTasks() async throws -> (tasks: [CKRecord], failureCount: Int)
    func listPendingTasks(for day: Date, timeZone: TimeZone) async throws -> (tasks: [CKRecord], failureCount: Int)
    func listCompletedTasks(for day: Date, timeZone: TimeZone) async throws -> (tasks: [CKRecord], failureCount: Int)
    func completeTask(id: CKRecord.ID, occurrenceDate: Date, timeZone: TimeZone) async throws -> CKRecord
    func listCompletions(for day: Date, timeZone: TimeZone) async throws -> (completions: [CKRecord], failureCount: Int)
    func completedTaskIDs(for day: Date, timeZone: TimeZone) async throws -> (taskIDs: Set<CKRecord.ID>, failureCount: Int)
    func completionCounts(during interval: DateInterval) async throws -> (counts: [CKRecord.ID: Int], failureCount: Int)
    func editTask(id: CKRecord.ID, using draft: ChoreDraft) async throws -> CKRecord
    func deleteTask(id: CKRecord.ID) async throws -> CKRecord.ID
    func registerHouseholdSubscriptions() async throws
}
