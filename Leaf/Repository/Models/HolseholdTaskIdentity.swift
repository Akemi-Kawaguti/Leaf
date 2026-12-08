//
//  HolseholdTaskIdentity.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import Foundation
import CloudKit

enum HouseholdTaskIdentity {
    static func authorAccountName(of task: CKRecord, currentAccountID: CKRecord.ID) -> String? {
        guard let creator = task.creatorUserRecordID else {
            return nil
        }
        
        if creator.recordName == CKCurrentUserDefaultName {
            return currentAccountID.recordName
        }
        
        return creator.recordName
    }
    
    static func tasks(_ tasks: [CKRecord], for resident: ResidentProfile?, currentAccountID: CKRecord.ID) -> [CKRecord] {
        guard let resident else { return tasks }
        
        return tasks.filter {
            authorAccountName(of: $0, currentAccountID: currentAccountID) == resident.accountRecordName
        }
    }
}
