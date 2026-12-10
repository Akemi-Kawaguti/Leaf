//
//  HolseholdTaskIdentity.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import Foundation
import CloudKit

/// Finds who created a household task.
enum HouseholdTaskIdentity {
    /// The account record name of the task creator, or `nil` if the task has no creator.
    ///
    /// CloudKit reports the signed-in user as the default user name, so it is replaced by `currentAccountID`.
    ///
    /// - Parameters:
    ///   - task: The task record.
    ///   - currentAccountID: The signed-in account.
    static func authorAccountName(of task: CKRecord, currentAccountID: CKRecord.ID) -> String? {
        guard let creator = task.creatorUserRecordID else {
            return nil
        }
        
        if creator.recordName == CKCurrentUserDefaultName {
            return currentAccountID.recordName
        }
        
        return creator.recordName
    }
    
    /// The tasks created by a resident.
    ///
    /// - Parameters:
    ///   - tasks: The tasks to filter.
    ///   - resident: The resident. Pass `nil` to keep every task.
    ///   - currentAccountID: The signed-in account.
    static func tasks(_ tasks: [CKRecord], for resident: ResidentProfile?, currentAccountID: CKRecord.ID) -> [CKRecord] {
        guard let resident else { return tasks }
        
        return tasks.filter {
            authorAccountName(of: $0, currentAccountID: currentAccountID) == resident.accountRecordName
        }
    }
}
