//
//  HouseholdInfo.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

struct HouseholdInfo: Identifiable, Equatable, Sendable {
    let id: CKRecord.ID
    let name: String
    let createdAt: Date
    let adminResidentID: CKRecord.ID
    let timeZoneIdentifier: String
    
    var timeZone: TimeZone {
            get throws {
                guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
                    throw HouseholdRepositoryError.invalidTimeZone(identifier: timeZoneIdentifier)
                }
                return zone
            }
        }
    
    init(id: CKRecord.ID, name: String, createdAt: Date, adminResidentID: CKRecord.ID, timeZoneIdentifier: String) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.adminResidentID = adminResidentID
        self.timeZoneIdentifier = timeZoneIdentifier
    }
}

struct HouseholdContext: Equatable, Sendable {
    let database: CKDatabase
    let zoneID: CKRecordZone.ID
    init(database: CKDatabase, zoneID: CKRecordZone.ID) {
        self.database = database
        self.zoneID = zoneID
    }
}

