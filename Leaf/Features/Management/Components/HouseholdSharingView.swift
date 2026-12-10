//
//  HouseholdSharingView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import Foundation
import SwiftUI
import UIKit
import CloudKit

/// The system sharing sheet for the household share.
///
/// Participants can be given read-write access, and the share is private, so
/// only the invited people can join.
struct HouseholdSharingView: UIViewControllerRepresentable {
    /// The share of the household zone.
    let share: CKShare
    
    /// Creates a `UICloudSharingController` for the share in the default container.
    func makeUIViewController(context: Context) -> some UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: CKContainer.default())
        
        controller.availablePermissions = [.allowPrivate, .allowReadWrite]
        
        return controller
    }
    
    /// Does nothing: the sharing controller does not change after it is created.
    func updateUIViewController(_ uiViewController: UIViewControllerType, context: Context) {}
}
