//
//  CloudKitError.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation

/// Errors of the task repository.
enum CloudKitError: Error {
    /// The account has no household. Create one or accept an invitation.
    case cannotFindHousehold
    /// The account already belongs to another household.
    case alreadyParticipatesInHousehold
    /// CloudKit returned a record of a type that was not expected.
    case unexpectedRecordType
    /// The account already owns a household.
    case alreadyOwnsHousehold
    /// The task is assigned to someone who is not in the household.
    case assigneeOutsideHousehold
    /// The task does not belong to the household.
    case taskOutsideHousehold
    /// Only the person who created the task can do this.
    case taskCreatorRequired
    /// The start and end of the day could not be calculated.
    case invalidDayInterval
    /// A completion record has no reference to its task.
    case missingChoreReference
}
