//
//  TaskCard.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

/// A square post-it card for a task, colored with the creator's color.
struct TaskCard: View {
    
    @Environment(\.colorScheme) var colorScheme

    /// The task title.
    let title: String
    /// The formatted date shown in a capsule.
    let date: String
    /// The asset name of the task icon.
    let icon: String
    /// The name of the task creator.
    let memberName: String
    /// The avatar asset of the task creator.
    let memberAvatar: String
    /// The color asset used as the card background.
    let memberColor: String

    private let cornerRadius: CGFloat = 18

    /// The card with the icon, the title and the author.
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {

            Text(title)
                .font(.custom("Grandstander", size: 16))
                .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                .lineLimit(2)

            Text(date)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(colorScheme == .light ? Color.white.opacity(0.55) : Color.black.opacity(0.55))
                .clipShape(Capsule())

            Spacer(minLength: 0)

            HStack(alignment: .bottom) {

                TaskIconView(key: icon)
                    .frame(width: 90, height: 80)
                    .opacity(0.65)

                Spacer()

                VStack(spacing: 2) {
                    Image(Face.postItAssetName(forAvatar: memberAvatar))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 36, height: 36)

                    Text(memberName)
                        .font(.custom("Grandstander", size: 10))
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                        .lineLimit(1)
                }
            }
        }
        .padding(10)
        .frame(width: 179, height: 179)
        .background(Color(memberColor))
        .clipShape(
            RoundedRectangle(cornerRadius: cornerRadius)
        )
        .glassEffect(
            .regular,
            in: RoundedRectangle(cornerRadius: cornerRadius)
        )
    }
}

#Preview {
    TaskCard(
        title: "Lavar a louça",
        date: "13 dez. 2026",
        icon: "Dish",
        memberName: "Mirella",
        memberAvatar: "Avatar5",
        memberColor: "postItPink"
    )
    .padding()
}

#Preview("Escuro") {
    TaskCard(
        title: "Lavar a louça",
        date: "13 dez. 2026",
        icon: "Dish",
        memberName: "Sarah",
        memberAvatar: "Avatar7",
        memberColor: "postItYellow"
    )
    .padding()
    .preferredColorScheme(.dark)
}
