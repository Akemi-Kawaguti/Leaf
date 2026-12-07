//
//  MainTabView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import SwiftUI

enum MainTab: Hashable {
    case home
    case tasks
    case management
}

struct MainTabView: View {
    
    @Binding var selectedTab: MainTab
    
    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Leaf", systemImage: "leaf", value: .home) {
                HomeView()
            }
            
            Tab("Tarefas", systemImage: "pencil.and.list.clipboard", value: .tasks) {
                TaskView()
            }
            
            Tab("Gestão", systemImage: "gear", value: .management) {
                ManagementView()
            }
        }
    }
}

#Preview {
    
    @Previewable @State var selectedTab: MainTab = .home
    
    MainTabView(selectedTab: $selectedTab)
}
