//
//  AppDelegate.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import UIKit
import CloudKit
import UserNotifications

/// Configures household change notifications and connects new scenes to the delegate that handles CloudKit invitations.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    
    /// The repository used to register household subscriptions.
    private let repository: any TaskRepositoryProtocol = CloudKitTaskRepository()
    
    /// Assigns the Leaf scene delegate to a connecting scene session.
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: nil,
            sessionRole: session.role
        )
        
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
    
    /// Registers for remote notifications and starts household subscription setup.
    ///
    /// Subscription registration continues asynchronously after launch.
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        application.registerForRemoteNotifications()
        
        Task {
            do {
                try await repository.registerHouseholdSubscriptions()
            } catch {
                #if DEBUG
                print("[Leaf] Falha ao registrar as notificações da residência: \(error.leafMessage)")
                print("[Leaf] Detalhe técnico: \(String(reflecting: error))")
                #endif
            }
        }
        
        return true
    }
    
    /// Posts a local household-change notification for recognized CloudKit subscriptions.
    ///
    /// Observers can use the notification to refresh their data. This handler reports `.noData` because it performs no fetch itself.
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable : Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        guard let notification = CKNotification(fromRemoteNotificationDictionary: userInfo),
              let subscriptionID = notification.subscriptionID else {
            completionHandler(.noData)
            return
        }
        
        guard subscriptionID == "household-private-changes" || subscriptionID == "household-shared-changes" else {
            completionHandler(.noData)
            return
        }
        
        print("Received CloudKit notification for subscription: ", subscriptionID)
        
        NotificationCenter.default.post(name: .householdDatabaseDidChange, object: nil)
        
        // The push is silent: turn the change into task notifications.
        Task {
            await TaskNotificationService.shared.refresh()
            completionHandler(.newData)
        }
    }
    
    /// Shows task notifications as banners while Leaf is open.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
