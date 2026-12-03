//
//  AppDelegate.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import UIKit
import CloudKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    
    private let repository: any TaskRepositoryProtocol = CloudKitTaskRepository()
    
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: nil,
            sessionRole: session.role
        )
        
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]?) -> Bool {
        application.registerForRemoteNotifications()
        
        Task {
            do {
                try await repository.registerHouseholdSubscriptions()
            } catch {
                print("Failed to register household subscriptions: ", error)
            }
        }
        
        return true
    }
    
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
        
        completionHandler(.noData)
    }
}
