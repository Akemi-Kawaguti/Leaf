//
//  HouseholdInfo.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// The household stored in CloudKit.
struct HouseholdInfo: Identifiable, Equatable, Sendable {
    /// The record ID of the household in its zone.
    let id: CKRecord.ID
    /// The household name.
    let name: String
    /// When the household was created.
    let createdAt: Date
    /// The record ID of the resident who administers the household.
    let adminResidentID: CKRecord.ID
    /// The identifier of the household time zone, for example `America/Sao_Paulo`.
    let timeZoneIdentifier: String
    
    /// The household time zone.
    ///
    /// - Throws: ``HouseholdRepositoryError/invalidTimeZone(identifier:)`` if the identifier is unknown.
    var timeZone: TimeZone {
            get throws {
                guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
                    throw HouseholdRepositoryError.invalidTimeZone(identifier: timeZoneIdentifier)
                }
                return zone
            }
        }
    
    /// Creates the household info.
    init(id: CKRecord.ID, name: String, createdAt: Date, adminResidentID: CKRecord.ID, timeZoneIdentifier: String) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.adminResidentID = adminResidentID
        self.timeZoneIdentifier = timeZoneIdentifier
    }
}

/// Where a household lives: the CloudKit database and the zone.
///
/// The owner uses the private database and participants use the shared database.
struct HouseholdContext: Equatable, Sendable {
    /// The private or the shared database.
    let database: CKDatabase
    /// The household zone.
    let zoneID: CKRecordZone.ID
    /// Creates a context from a database and a zone.
    init(database: CKDatabase, zoneID: CKRecordZone.ID) {
        self.database = database
        self.zoneID = zoneID
    }
}

