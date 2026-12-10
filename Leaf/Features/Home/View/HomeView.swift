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
    /// The task list of the Home tab.
    var body: some View {
        HouseholdTasksScreen(mode: .home)
    }
}

#Preview {
    HomeView()
}

#Preview("Empty State - Home") {
    ZStack {
        Color.appBg
            .ignoresSafeArea()

        VStack(spacing: 10) {
            Image(systemName: "app.slash")
                .font(.system(size: 48, weight: .semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Text("Nenhuma tarefa prevista")
                .font(.custom("Grandstander-Bold", size: 20))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)

            Text("Não há tarefas pendentes neste dia para ver por aqui.")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 270)
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 24)
    }
}
