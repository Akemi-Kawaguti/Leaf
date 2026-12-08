//
//  TaskCard.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

struct TaskCard: View {

    let title: String
    let date: String
    let icon: String
    let memberName: String
    let memberAvatar: String
    let memberColor: String

    private let cornerRadius: CGFloat = 18

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {

            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(2)

            Text(date)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.white.opacity(0.55))
                .clipShape(Capsule())

            Spacer(minLength: 0)

            HStack(alignment: .bottom) {

                Image(icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 90, height: 80)
                    .opacity(0.65)

                Spacer()

                VStack(spacing: 2) {
                    Image(memberAvatar)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 36, height: 36)

                    Text(memberName)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.primary)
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

