//
//  SceneDelegate.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import UIKit
import CloudKit

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    
    private let repository: any TaskRepositoryProtocol = CloudKitTaskRepository()
    
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        
        guard let metadata = connectionOptions.cloudKitShareMetadata else {
            return
        }
        
        handleShareInvitation(metadata)
    }
    
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        handleShareInvitation(metadata)
    }
    
    private func handleShareInvitation(_ metadata: CKShare.Metadata) {
        print("Received share invitation for \(metadata.containerIdentifier)")
        
        Task {
            do {
                try await repository.acceptHouseholdInvitation(metadata)
            } catch {
                print("Failed to accept household invitation: ", error)
            }
        }
    }
}
