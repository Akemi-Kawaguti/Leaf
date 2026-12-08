//
//  OnBoardingItem.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI

struct OnBoardingItem: Identifiable, Sendable {
    var id: String = UUID().uuidString
    var symbol: String
    var tint: Color = .black
    var background: Color
}

@resultBuilder
struct OnBoardingBuilder {
    static func buildBlock(
        _ i0: OnBoardingItem,
        _ i1: OnBoardingItem,
        _ i2: OnBoardingItem,
        _ i3: OnBoardingItem,
        _ i4: OnBoardingItem,
        _ i5: OnBoardingItem,
        _ i6: OnBoardingItem
    ) -> [OnBoardingItem] {
        [i0, i1, i2, i3, i4, i5, i6]
    }

    @available(*, unavailable, message: "Exactly 7 items are required")
    static func buildBlock(_ items: OnBoardingItem...) -> [OnBoardingItem] {
        items
    }
}
