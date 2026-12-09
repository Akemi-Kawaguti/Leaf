//
//  NotificationPermission.swift
//  Leaf
//

import Foundation
import UserNotifications

/// Asks for permission to show notifications, in a single place.
enum NotificationPermission {
    /// Asks for permission the first time, and reports whether notifications can be shown.
    ///
    /// The system prompt appears only while the status is `.notDetermined`.
    /// After that, the method only reads the current status.
    ///
    /// - Returns: `true` if Leaf can show alerts.
    @discardableResult
    static func requestIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    /// Whether Leaf can show alerts, without asking.
    static func isAuthorized() async -> Bool {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        return status == .authorized || status == .provisional || status == .ephemeral
    }
}
