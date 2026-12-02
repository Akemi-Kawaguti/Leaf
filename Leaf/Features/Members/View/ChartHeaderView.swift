//
//  ChartHeaderView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI

struct ChartHeaderView: View {
    let title: String
    let total: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .bold()
            Text("Total: \(total)")
                .fontWeight(.semibold)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}