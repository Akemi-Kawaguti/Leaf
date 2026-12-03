//
//  ContentView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI
import CoreData

struct ContentView: View {
    
    var body: some View {
     
        }
    }


#Preview {
    ContentView().environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
