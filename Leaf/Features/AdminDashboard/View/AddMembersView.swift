//
//  AddmembersView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

struct AddMembersView: View {
    
    let repository: any TaskRepositoryProtocol
    
    var body: some View {
        InviteMembersButton(repository: repository)
    }
}

#Preview {
    AddMembersView(repository: CloudKitTaskRepository())
}
