//
//  ManagementSession.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import CloudKit
import Foundation

/// What the management screen needs once the household is fully set up.
struct ManagementSession {
    let context: HouseholdContext
    let household: HouseholdInfo
    let currentResident: ResidentProfile
    /// The iCloud account of the current user, in the form the task view models expect.
    let currentAccountID: CKRecord.ID
    /// The household time zone, shared by every resident.
    let timeZone: TimeZone
}

/// Where loading the management session stands.
enum ManagementSessionState {
    case loading
    case ready(ManagementSession)
    /// The household or the profile is not finished. Nothing is lost; setup
    /// can be resumed once the missing data exists.
    case incomplete(HouseholdSetupStatus)
    case failed(any Error)
}

extension ManagementSession {

    /// Resumes household setup and, when it is complete, builds the session.
    ///
    /// Safe to call every time the screen appears: setup only creates what is
    /// missing.
    ///
    /// - Returns: `.ready` or `.incomplete`.
    /// - Throws: A repository or CloudKit error. The caller shows it and can retry.
    static func load(
        coordinator: HouseholdSetupCoordinator = .shared,
        container: CKContainer = .default()
    ) async throws -> ManagementSessionState {
        let status = try await coordinator.resume()

        guard case .completed(let result) = status else {
            return .incomplete(status)
        }

        let accountID = try await container.userRecordID()
        let timeZone = try result.household.timeZone

        return .ready(
            ManagementSession(
                context: result.context,
                household: result.household,
                currentResident: result.resident,
                currentAccountID: accountID,
                timeZone: timeZone
            )
        )
    }
}
