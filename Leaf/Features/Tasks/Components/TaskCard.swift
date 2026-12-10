//
//  TaskCard.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

/// A square post-it card for a task, colored with the creator's color.
struct TaskCard: View {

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

    /// The color of the texts. The card background is always a light post-it color,
    /// so the text stays black in dark mode too (`.primary` would turn white).
    private let textColor = Color.black

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {

            Text(title)
                .font(.custom("Grandstander", size: 16))
                .foregroundStyle(textColor)
                .lineLimit(2)

            Text(date)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(textColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.white.opacity(0.55))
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
                        .foregroundStyle(textColor)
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
