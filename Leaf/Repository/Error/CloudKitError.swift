//
//  CloudKitError.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation

/// Errors thrown by ``CloudKitTaskRepository`` and the household task operations.
enum CloudKitError: Error {
    /// The current account neither owns nor participates in a household.
    case cannotFindHousehold
    /// The current account already participates in a household shared by another user.
    case alreadyParticipatesInHousehold
    /// A record fetched from CloudKit does not have the expected record type.
    case unexpectedRecordType
    /// The current account already owns a household, so it cannot join another one.
    case alreadyOwnsHousehold
    /// The resident assigned to a task does not belong to the current household.
    case assigneeOutsideHousehold
    /// The task record is not in the zone of the current household.
    case taskOutsideHousehold
    /// The operation requires the current account to be the task creator.
    ///
    /// Also thrown when the task has no recorded creator.
    case taskCreatorRequired
    /// The calendar could not compute the interval of a day or week.
    case invalidDayInterval
    /// A `Completion` record does not reference the task it completes.
    case missingChoreReference
}
