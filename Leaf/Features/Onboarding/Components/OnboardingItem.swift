//
//  OnBoardingItem.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI

/// One shape of the onboarding animation.
struct OnBoardingItem: Identifiable, Sendable {
    /// A unique identifier for the item.
    var id: String = UUID().uuidString
    /// The name of the image asset drawn on the shape.
    var symbol: String
    /// The color of the image.
    var tint: Color = .black
    /// The fill color of the shape.
    var background: Color
}

/// Builds the list of items of ``OnBoardingView``.
///
/// The animation is designed for exactly seven items, so any other number of
/// items is a compile-time error.
@resultBuilder
struct OnBoardingBuilder {
    /// Combines exactly seven items.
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

    /// Rejects any number of items other than seven.
    @available(*, unavailable, message: "Exactly 7 items are required")
    static func buildBlock(_ items: OnBoardingItem...) -> [OnBoardingItem] {
        items
    }
}
