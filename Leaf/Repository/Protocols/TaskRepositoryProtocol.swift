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
    
    /// Creates a pending task in the current user's household.
    ///
    /// - Parameter draft: The title, icon, priority, repeat days and schedule for the new task.
    /// - Throws: `CloudKitError.cannotFindHousehold` if the user has no household,
    ///   or a CloudKit error if the household lookup or save fails.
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
    
    /// Lists the tasks in the current user's household.
    ///
    /// - Returns: `tasks` contains the records loaded successfully.
    ///   `failureCount` is the number of individual records that failed to load
    ///   across all fetched pages. An empty list with zero failures means the
    ///   query found no tasks.
    /// - Throws: `CloudKitError.cannotFindHousehold` if the user has no household.
    ///   Errors that prevent the query or a subsequent page from loading are
    ///   propagated to the caller.
    func listTasks() async throws -> (tasks: [CKRecord], failureCount: Int)
    
    /// Lists household tasks that are pending for a calendar day.
    ///
    /// Scheduled and repeating tasks are checked against that day's occurrences.
    /// An unscheduled task is eligible from its creation day until it has a
    /// completion before the end of the requested day.
    ///
    /// - Parameters:
    ///   - day: A date within the day to display.
    ///   - timeZone: The time zone used to determine day boundaries and weekdays.
    /// - Returns: The tasks identified as pending and the number of individual
    ///   failures encountered. A partial completion lookup can cause a whole
    ///   group of tasks to be omitted, so `failureCount` is not a count of
    ///   omitted tasks.
    /// - Throws: `CloudKitError.invalidDayInterval` if the day interval cannot be determined,
    ///   `CloudKitError.cannotFindHousehold` if the household cannot be resolved,
    ///   `CloudKitError.missingChoreReference` if the completed chore reference cannot be found, or a CloudKit request fails.
    func listPendingTasks(for day: Date, timeZone: TimeZone) async throws -> (tasks: [CKRecord], failureCount: Int)
    
    /// Lists distinct household tasks with a completion for the requested occurrence day.
    ///
    /// - Parameters:
    ///   - day: A date within the occurrence day to display.
    ///   - timeZone: The time zone used to determine the day's boundaries.
    /// - Returns: The task records retrieved successfully and the combined
    ///   failure count from reading completions and retrieving their tasks.
    /// - Throws: `CloudKitError.invalidDayInterval` if the day interval cannot be determined,
    ///   `CloudKitError.cannotFindHousehold` if the household cannot be resolved,
    ///   `CloudKitError.missingChoreReference` if the completed chore reference cannot be found, or a CloudKit request fails.
    func listCompletedTasks(for day: Date, timeZone: TimeZone) async throws -> (tasks: [CKRecord], failureCount: Int)
    
    /// Records a completion for a task created by the current user.
    ///
    /// An unscheduled task has one completion. A scheduled or repeating task
    /// can have one completion per occurrence day. Completing the same
    /// occurrence again returns its existing completion.
    ///
    /// - Parameters:
    ///   - id: The identifier of the task being completed.
    ///   - occurrenceDate: The occurrence being marked complete. The repository
    ///     records the actual completion time separately in `completedAt`.
    ///   - timeZone: The time zone used to identify the occurrence's calendar day.
    /// - Returns: The existing or newly saved `Completion` record.
    /// - Throws: `CloudKitError.taskCreatorRequired` if the task fails household or creator validation,
    ///   `CloudKitError.unexpectedRecordType` if a record has an unexpected type,
    ///   `CloudKitError.taskOutsideHousehold` if the record is outside the household,
    ///   `CloudKitError.cannotFindHousehold` if the household cannot be retrieved, or a CloudKit request fails.
    func completeTask(id: CKRecord.ID, occurrenceDate: Date, timeZone: TimeZone) async throws -> CKRecord
    
    /// Lists completion records whose occurrence date falls on the requested day.
    ///
    /// - Parameters:
    ///   - day: A date within the occurrence day to query.
    ///   - timeZone: The time zone used to determine the day's boundaries.
    /// - Returns: The completion records retrieved successfully and the number
    ///   of individual records that failed to load.
    /// - Throws: `CloudKitError.invalidDayInterval` if the day interval cannot be determined,
    ///   `CloudKitError.cannotFindHousehold` if the household cannot be retrieved, or the query fails.
    func listCompletions(for day: Date, timeZone: TimeZone) async throws -> (completions: [CKRecord], failureCount: Int)
    
    /// Collects the distinct task identifiers referenced by a day's completions.
    ///
    /// - Parameters:
    ///   - day: A date within the occurrence day to query.
    ///   - timeZone: The time zone used to determine the day's boundaries.
    /// - Returns: The referenced task identifiers and a failure count that
    ///   includes unreadable completions and missing task references.
    /// - Throws: `CloudKitError.invalidDayInterval` if the day interval cannot be determined,
    ///   `CloudKitError.missingChoreReference` if the completed chore reference cannot be found, or the query fails.
    func completedTaskIDs(for day: Date, timeZone: TimeZone) async throws -> (taskIDs: Set<CKRecord.ID>, failureCount: Int)
    
    /// Counts completions by resident using the time each completion was recorded.
    ///
    /// The interval includes its start and excludes its end. Counts use
    /// `completedAt`, so a task completed today for an earlier occurrence
    /// contributes to today's total.
    ///
    /// - Parameter interval: The reporting interval for the collaboration chart.
    /// - Returns: Counts keyed by the completion creator's user record ID,
    ///   plus the number of records that could not be read or attributed.
    /// - Throws: `CloudKitError.cannotFindHousehold` if the household cannot be retrieved, or a CloudKit request fails.
    func completionCounts(during interval: DateInterval) async throws -> (counts: [CKRecord.ID: Int], failureCount: Int)
    
    /// Updates a household task created by the current user.
    ///
    /// The draft supplies all editable fields. Passing `nil` as its scheduled
    /// date clears the previous date.
    ///
    /// - Parameters:
    ///   - id: The identifier of the task to update.
    ///   - draft: The replacement values for the task's editable fields.
    /// - Returns: The saved task with its original record identifier.
    /// - Throws: `CloudKitError.cannotFindHousehold` if the household cannot be retrieved,
    ///   `CloudKitError.taskOutsideHousehold` if the record is outside the household or
    ///   `CloudKitError.unexpectedRecordType` if has an unexpected type,
    ///   `CloudKitError.taskCreatorRequired`  if the user is not its creator, or the save fails.
    func editTask(id: CKRecord.ID, using draft: ChoreDraft) async throws -> CKRecord
    
    /// Deletes a household task created by the current user.
    ///
    /// Deleting the task also removes completion records linked to it through
    /// the repository's cascading task reference.
    ///
    /// - Parameter id: The identifier of the task to delete.
    /// - Returns: The identifier of the deleted task.
    /// - Throws: `CloudKitError.cannotFindHousehold` if the household cannot be retrieved,
    ///   `CloudKitError.taskOutsideHousehold` if belongs to another household,
    ///   `CloudKitError.unexpectedRecordType` if has an unexpected type,
    ///   `CloudKitError.taskCreatorRequired` if has a different or unknown creator, or the delete fails.
    func deleteTask(id: CKRecord.ID) async throws -> CKRecord.ID
    
    /// Registers for database changes in the private and shared CloudKit databases.
    ///
    /// Existing subscriptions with the household subscription identifiers are reused.
    /// - Throws: A CloudKit error if subscriptions cannot be retrieved or saved.
    func registerHouseholdSubscriptions() async throws
    
    func householdContext() async throws -> HouseholdContext
}
