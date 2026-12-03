//
//  TaskRepositoryProtocol.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import CloudKit

protocol TaskRepositoryProtocol {
    func createTask(title: String, assigneeIDs: [CKRecord.ID]) async throws
    func createHousehold() async throws
    func prepareHouseholdShare() async throws -> CKShare
    func acceptHouseholdInvitation(_ metadata: CKShare.Metadata) async throws
    func listTasks() async throws -> (tasks: [CKRecord], failureCount: Int)
    func completeTask(id: CKRecord.ID) async throws -> CKRecord
    func editTask(id: CKRecord.ID, to newTitle: String) async throws -> CKRecord
    func deleteTask(id: CKRecord.ID) async throws -> CKRecord.ID
    func registerHouseholdSubscriptions() async throws
    func updateAssignees(taskID: CKRecord.ID, assigneeIDs: [CKRecord.ID]) async throws -> CKRecord
}
