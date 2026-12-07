//
//  LeafApp.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI
import CoreData

@main
struct LeafApp: App {
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            OnboardingFlowView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
