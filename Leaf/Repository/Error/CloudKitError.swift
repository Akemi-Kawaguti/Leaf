//
//  CloudKitError.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation

enum CloudKitError: Error {
    case cannotFindHousehold
    case alreadyParticipatesInHousehold
    case unexpectedRecordType
    case alreadyOwnsHousehold
    case assigneeOutsideHousehold
    case taskOutsideHousehold
    case taskCreatorRequired
    case invalidDayInterval
    case missingChoreReference
}
