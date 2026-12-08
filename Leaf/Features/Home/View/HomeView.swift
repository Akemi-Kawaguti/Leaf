//
//  HomeView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 07/12/26.
//

import SwiftUI

/// The "Leaf" tab: a week picker and the pending tasks of the selected day.
///
/// The content is provided by ``HouseholdTasksScreen`` in the ``HouseholdTasksMode/home`` mode.
struct HomeView: View {
    var body: some View {
        HouseholdTasksScreen(mode: .home)
    }
}

#Preview {
    HomeView()
}
