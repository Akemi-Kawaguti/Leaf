//
//  ResidentRepositoryProtocol.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

protocol ResidentRepositoryProtocol: Sendable {

    func currentResidentRecordID(
        in context: HouseholdContext
    ) async throws -> CKRecord.ID

    func getOrCreateCurrentResident(
        draft: ResidentDraft,
        householdID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> ResidentProfile

    func fetchCurrentResident(
        in context: HouseholdContext
    ) async throws -> ResidentProfile?

    func updateCurrentResident(
        draft: ResidentDraft,
        in context: HouseholdContext
    ) async throws -> ResidentProfile

    func fetchResidents(
        householdID: CKRecord.ID,
        cursor: CKQueryOperation.Cursor?,
        limit: Int?,
        in context: HouseholdContext
    ) async throws -> ResidentPage

}
