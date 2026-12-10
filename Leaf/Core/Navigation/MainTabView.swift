//
//  MainTabView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import SwiftUI
/// The tabs of the main interface.
enum MainTab: Hashable {
    /// The "Leaf" tab, with the tasks of the selected day. See ``HomeView``.
    case home
    /// The "Tarefas" tab, where tasks are listed, created and edited. See ``TaskView``.
    case tasks
    /// The "Gestão" tab, with household members and reports. See ``ManagementView``.
    case management
}

/// The tab bar shown after onboarding.
struct MainTabView: View {
    /// The selected tab.
    @Binding var selectedTab: MainTab
    
    /// The tab bar with the home, tasks and management tabs.
    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Leaf", systemImage: "leaf", value: .home) {
                HomeView()
            }
            
            Tab("Tarefas", systemImage: "pencil.and.list.clipboard", value: .tasks) {
                TaskView()
            }
            
            Tab("Gestão", systemImage: "gear", value: .management) {
                ManagementView(isSelected: selectedTab == .management)
            }
        }
    }
}

#Preview {
    
    @Previewable @State var selectedTab: MainTab = .home
    
    MainTabView(selectedTab: $selectedTab)
}
