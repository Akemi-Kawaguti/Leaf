//
//  AddmembersView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

struct AddMembersView: View {
    
    let repository: any TaskRepositoryProtocol
    let onFinish: () -> Void
    
    var body: some View {
        VStack {
            InviteMembersButton(repository: repository)
            
            ComponentButton(textButton: "Registrar tarefas") {
                onFinish()
            }
        }
    }
}

#Preview {
    AddMembersView(repository: CloudKitTaskRepository(), onFinish: {})
}
