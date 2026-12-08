//
//  Persistence.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 26/11/26.
//

import CoreData

/// The Core Data stack of the app, backed by `NSPersistentCloudKitContainer`.
///
/// Household data is read and written through the CloudKit repositories
/// (``CloudKitTaskRepository``, ``CloudKitHouseholdRepository`` and
/// ``CloudKitResidentRepository``). This controller only provides the
/// `managedObjectContext` placed in the SwiftUI environment by ``LeafApp``.
struct PersistenceController {
    /// The controller used by the running app, backed by a store on disk.
    static let shared = PersistenceController()

    /// A controller with an in-memory store, for SwiftUI previews.
    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        for _ in 0..<10 {
//            let newItem = Item(context: viewContext)
//            newItem.timestamp = Date()
        }
        do {
            try viewContext.save()
        } catch {
            // Replace this implementation with code to handle the error appropriately.
            // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        return result
    }()

    /// The container that loads the `Leaf` data model.
    let container: NSPersistentCloudKitContainer

    /// Creates the Core Data stack and loads its persistent stores.
    ///
    /// - Parameter inMemory: When `true`, the store is written to `/dev/null`, so
    ///   nothing is persisted. Use it for previews and tests.
    ///
    /// - Important: The initializer stops the app with `fatalError(_:file:line:)`
    ///   if a persistent store cannot be loaded.
    init(inMemory: Bool = false) {
        container = NSPersistentCloudKitContainer(name: "Leaf")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                // Replace this implementation with code to handle the error appropriately.
                // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.

                /*
                 Typical reasons for an error here include:
                 * The parent directory does not exist, cannot be created, or disallows writing.
                 * The persistent store is not accessible, due to permissions or data protection when the device is locked.
                 * The device is out of space.
                 * The store could not be migrated to the current model version.
                 Check the error message to determine what the actual problem was.
                 */
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        })
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}
