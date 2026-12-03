//
//  Toolbar.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 03/12/26.
//

import SwiftUI

struct AppToolbar: ToolbarContent {
    var onNotificacoes: () -> Void
    var onAdicionar: () -> Void

    var body: some ToolbarContent {
        
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onNotificacoes) {
                Image(systemName: "bell")
            }
            .accessibilityLabel("Notificações das tarefas")
        }

       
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
