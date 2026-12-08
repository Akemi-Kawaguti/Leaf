//
//  HouseholdInfo.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

/// The `Household` record that describes a residence.
///
/// Read it with ``HouseholdRepositoryProtocol/fetchHousehold(in:)``. The record
/// always has the record name `"household"` in the household zone.
struct HouseholdInfo: Identifiable, Equatable, Sendable {
    /// The record ID of the household.
    let id: CKRecord.ID
    /// The household name.
    let name: String
    /// The date the household record was created.
    let createdAt: Date
    /// The record ID of the administrator's ``ResidentProfile``.
    ///
    /// This is a Leaf concept and grants no CloudKit permission.
    let adminResidentID: CKRecord.ID
    /// The identifier of the household time zone, for example `"America/Sao_Paulo"`.
    let timeZoneIdentifier: String
    
    /// The household time zone.
    ///
    /// Every resident uses this time zone to decide which day a task belongs to.
    ///
    /// - Throws: ``HouseholdRepositoryError/invalidTimeZone(identifier:)`` if the
    ///   stored identifier does not name a known time zone.
    var timeZone: TimeZone {
            get throws {
                guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
                    throw HouseholdRepositoryError.invalidTimeZone(identifier: timeZoneIdentifier)
                }
                return zone
            }
        }
    
    /// Creates household information from its stored values.
    init(id: CKRecord.ID, name: String, createdAt: Date, adminResidentID: CKRecord.ID, timeZoneIdentifier: String) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.adminResidentID = adminResidentID
        self.timeZoneIdentifier = timeZoneIdentifier
    }
}

/// The database and zone through which the current account reaches its household.
///
/// The owner reaches the household zone through the private database. A
/// resident who joined through an invitation reaches the same zone through the
/// shared database.
struct HouseholdContext: Equatable, Sendable {
    /// The private or shared database that contains the household zone.
    let database: CKDatabase
    /// The household zone, including its owner name.
    let zoneID: CKRecordZone.ID
    /// Creates a context from a database and a zone.
    init(database: CKDatabase, zoneID: CKRecordZone.ID) {
        self.database = database
        self.zoneID = zoneID
    }
}

