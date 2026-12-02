//
//  SelectionTooltip.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI

struct SelectionTooltip: View {
    let date: Date
    let value: Int

    var body: some View {
        VStack {
            Text(date, format: .dateTime.month(.wide))
                .bold()
            Text("\(value)")
                .font(.title3.bold())
        }
        .foregroundStyle(.white)
        .padding(12)
        .frame(width: 120)
        .background(RoundedRectangle(cornerRadius: 10).fill(.pink.gradient))
    }
}