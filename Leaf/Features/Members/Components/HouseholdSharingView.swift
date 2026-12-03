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

struct HouseholdSharingView: UIViewControllerRepresentable {
    let share: CKShare
    
    func makeUIViewController(context: Context) -> some UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: CKContainer.default())
        
        controller.availablePermissions = [.allowPrivate, .allowReadWrite]
        
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIViewControllerType, context: Context) {}
}
