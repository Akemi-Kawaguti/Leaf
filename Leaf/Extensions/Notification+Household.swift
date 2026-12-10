//
//  Notification+Household.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation

/// Notifications posted by Leaf to coordinate household data refreshes.
extension Notification.Name {
    /// Posted when the household data in CloudKit may have changed.
    ///
    /// ``AppDelegate`` posts it when a household database subscription delivers a
    /// remote notification, and ``SceneDelegate`` posts it after accepting a
    /// household invitation. Screens that show household data observe it to reload.
    static let householdDatabaseDidChange = Notification.Name("householdDatabaseDidChange")
    
    /// Posted after the household was deleted, so the app returns to onboarding.
    static let householdWasDeleted = Notification.Name("householdWasDeleted")
}
