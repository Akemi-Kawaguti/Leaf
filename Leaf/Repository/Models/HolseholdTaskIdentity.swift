//
//  HolseholdTaskIdentity.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import Foundation
import CloudKit

/// Identifies who created a task, and filters tasks by their creator.
///
/// CloudKit reports the creator of records created by the current account as
/// `CKCurrentUserDefaultName` instead of the real account record name. These
/// helpers replace that placeholder, so creators can be compared with
/// ``ResidentProfile/accountRecordName``.
enum HouseholdTaskIdentity {
    /// Returns the account record name of the user who created a task.
    ///
    /// - Parameters:
    ///   - task: The task record.
    ///   - currentAccountID: The current iCloud account, used to resolve the
    ///     `CKCurrentUserDefaultName` placeholder.
    /// - Returns: The creator's account record name, or `nil` if the record has
    ///   no creator information.
    static func authorAccountName(of task: CKRecord, currentAccountID: CKRecord.ID) -> String? {
        guard let creator = task.creatorUserRecordID else {
            return nil
        }
        
        if creator.recordName == CKCurrentUserDefaultName {
            return currentAccountID.recordName
        }
        
        return creator.recordName
    }
    
    /// Returns the tasks created by a resident.
    ///
    /// - Parameters:
    ///   - tasks: The tasks to filter.
    ///   - resident: The resident whose tasks to keep. Pass `nil` to keep all tasks.
    ///   - currentAccountID: The current iCloud account.
    /// - Returns: The tasks whose creator matches the resident's account.
    static func tasks(_ tasks: [CKRecord], for resident: ResidentProfile?, currentAccountID: CKRecord.ID) -> [CKRecord] {
        guard let resident else { return tasks }
        
        return tasks.filter {
            authorAccountName(of: $0, currentAccountID: currentAccountID) == resident.accountRecordName
        }
    }
}
