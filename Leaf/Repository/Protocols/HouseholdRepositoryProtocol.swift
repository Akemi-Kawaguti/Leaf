//
//  HouseholdRepositoryProtocol.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 07/12/26.
//

import Foundation
import CloudKit

protocol HouseholdRepositoryProtocol: Sendable {

    func getOrCreateHousehold(
        name: String,
        timeZone: TimeZone,
        adminResidentID: CKRecord.ID,
        in context: HouseholdContext
    ) async throws -> HouseholdInfo

}
