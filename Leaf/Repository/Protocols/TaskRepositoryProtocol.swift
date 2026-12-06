//
//  TaskRepositoryProtocol.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import CloudKit

/// Provides access to the current user's household, tasks, and completion history.
///
/// A user can own one household or participate in one shared by another user.
protocol TaskRepositoryProtocol {
    func createTask(_ draft: ChoreDraft) async throws
    
    /// Creates a household for the current user if they do not already own one.
    ///
    /// Calling this method again as the owner succeeds and preserves the
    /// existing household.
    ///
    /// - Throws: `CloudKitError.alreadyParticipatesInHousehold` if the user
    ///   already participates in a shared household. Errors encountered while
    ///   looking up or saving the household are also propagated.
    func createHousehold() async throws
    
    /// Retrieves or creates the share for the current user's household zone.
    ///
    /// Repeated calls return the existing share. The caller can present the
    /// returned share to let the owner invite residents.
    ///
    /// - Returns: The saved share for the owner's household zone.
    /// - Throws: `CloudKitError.cannotFindHousehold` if the user has no owned
    ///   household, `CloudKitError.unexpectedRecordType` if the share record
    ///   has an unexpected type, or a CloudKit error if a request fails.
    func prepareHouseholdShare() async throws -> CKShare
    
    /// Accepts an invitation to join a household.
    ///
    /// Opening an invitation to a household the user already participates in
    /// succeeds without accepting the share a second time.
    ///
    /// - Parameter metadata: The share metadata delivered by the system when
    ///   the user opens the invitation.
    /// - Throws: `CloudKitError.alreadyParticipatesInHousehold` if the user
    ///   participates in a different household, `CloudKitError.alreadyOwnsHousehold`
    ///   if the user owns a household, or a CloudKit error if a request fails.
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
