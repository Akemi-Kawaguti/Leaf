//
//  HomeTaskCard.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import SwiftUI

/// A full-width card for a task on the home screen, colored with the creator's color.
struct HomeTaskCard: View {
    /// The task to display.
    let task: TaskCardData

    /// The task title, the date and the author.
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 16) {
                Text(task.title)
                    .font(.headline)
                    .lineLimit(2)

                Spacer(minLength: 0)

                HStack(spacing: 6) {
                    Image(Face.postItAssetName(forAvatar: task.memberAvatar))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 22, height: 22)
                        .accessibilityHidden(true)

                    Text(task.memberName)
                        .font(.caption)
                }
            }

            Spacer(minLength: 0)

            TaskIconView(key: task.icon)
                .frame(width: 76, height: 76)
                .opacity(0.55)
                .accessibilityHidden(true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .background(Color(task.memberColor), in: .rect(cornerRadius: 20))
        .contentShape(.rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}
