//
//  Toolbar.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 03/12/26.
//

import SwiftUI
/// The toolbar of the main screens, with a button to add a task.
struct AppToolbar: ToolbarContent {
    /// Called when the user opens the notifications.
    ///
    /// - Note: No notifications button is shown yet, so this closure is not called.
    var onNotificacoes: () -> Void
    /// Called when the user taps the add button.
    var onAdicionar: () -> Void

    var body: some ToolbarContent {
        
       
        ToolbarSpacer(.fixed, placement: .topBarTrailing)

      
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onAdicionar) {
                Image(systemName: "plus")
            }
            .buttonStyle(.borderedProminent)
            .tint(Color("AccentColor"))
            .accessibilityLabel("Adicionar")
        }
    }
}

#Preview {
    NavigationStack {
        Color.clear
            .navigationTitle("Tarefas")
            .toolbar {
                AppToolbar(
                    onNotificacoes: { },
                    onAdicionar: { }
                )
            }
    }
}
