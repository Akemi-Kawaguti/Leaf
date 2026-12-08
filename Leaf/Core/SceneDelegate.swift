//
//  SceneDelegate.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import UIKit
import CloudKit

/// Handles household invitations delivered when a scene connects or while an existing scene is available.
final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    
    /// Starts processing a household invitation included in the scene's connection options.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        
        guard let metadata = connectionOptions.cloudKitShareMetadata else {
            return
        }
        
        handleShareInvitation(metadata)
    }
    
    /// Forwards a CloudKit invitation delivered to an existing window scene to the household invitation handler.
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        handleShareInvitation(metadata)
    }
    
    /// Asks the repository to accept a household invitation and logs any failure.
    ///
    /// - Parameter metadata: The share metadata supplied by the scene callback.
    private func handleShareInvitation(_ metadata: CKShare.Metadata) {
        HouseholdInvitationInbox.shared.receive(metadata)
    }
}
