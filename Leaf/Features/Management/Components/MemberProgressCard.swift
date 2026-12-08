//
//  MemberProgressCard.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import SwiftUI

/// Card "Tarefas por membro": one colored progress bar per resident.
struct MemberProgressCard: View {
    let progress: [ResidentWeeklyProgress]
    let currentResidentID: ResidentProfile.ID

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Tarefas por membro")
                .font(AppFont.bodyEmphasized)

            ForEach(progress) { item in
                row(for: item)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: .rect(cornerRadius: 16))
    }

    private func row(for item: ResidentWeeklyProgress) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(item.resident.id == currentResidentID ? "Você" : item.resident.name)
                    .font(AppFont.subheadline)
                Spacer()
                Text("\(item.progress.completed)/\(item.progress.total)")
                    .font(AppFont.subheadline)
                    .foregroundStyle(.secondary)
            }

            ProgressView(
                value: Double(item.progress.completed),
                total: Double(max(item.progress.total, 1))
            )
            .tint(Color(item.resident.color))
        }
        .accessibilityElement(children: .combine)
    }
}
