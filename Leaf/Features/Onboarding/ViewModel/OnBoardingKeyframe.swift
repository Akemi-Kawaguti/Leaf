//
//  OnBoardingKeyframe.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI
import Observation

/// The animated values of one frame of the onboarding animation.
@Animatable
struct OnBoardingKeyframe: Sendable {
    /// The shape morph, from `0` (triangle) to `1` (circle).
    var shapeProgress: CGFloat = 0
    /// Which item is highlighted. The integer part is the index of the highlighted item.
    var itemProgress: CGFloat = 0
    /// The rotation of the whole group, in degrees.
    var rotation: CGFloat = 0
}

/// The geometry of one item in a frame of the onboarding animation.
struct ItemMetrics {
    /// The angle of the item around the center, in degrees.
    let angle: CGFloat
    /// The shape morph of the item.
    let shapeProgress: CGFloat
    /// How far the item is from being highlighted: `0` when highlighted, `1` otherwise.
    let indexProgress: CGFloat
    /// An extra vertical offset that spreads the items apart.
    let adjustmentOffset: CGFloat
    /// The horizontal stretch applied while the shape morphs.
    let stretchProgress: CGFloat
    /// The width and height of the item.
    let itemSize: CGFloat
    /// Whether the item is drawn above the others.
    let isElevated: Bool
}

/// Holds the items and computes the keyframes of ``OnBoardingView``.
@Observable
@MainActor
final class OnBoardingViewModel {
    /// Changing this value plays the animation.
    var trigger: Bool = false
    /// The items to animate.
    let items: [OnBoardingItem]
    
    /// Creates a view model for the given items.
    init(items: [OnBoardingItem], trigger: Bool = false) {
        self.items = items
        self.trigger = trigger
    }
    
    /// Plays the animation once.
    func toggleTrigger() {
        trigger.toggle()
    }
    
    /// Computes the geometry of an item in a frame.
    ///
    /// - Parameters:
    ///   - item: The item to draw.
    ///   - frame: The current keyframe values.
    /// - Returns: The angle, size, offsets and progress values of the item.
    func metrics(for item: OnBoardingItem, frame: OnBoardingKeyframe) -> ItemMetrics {
        let index = items.firstIndex(where: { $0.id == item.id }) ?? 0
        let count = max(items.count, 1)
        let angle = (360 / CGFloat(count)) * CGFloat(index)
        
        let shapeProgress = frame.shapeProgress
        let indexProgress = 1 - max(1 - abs(frame.itemProgress - CGFloat(index + 1)), 0)
        
        let adjustmentSize: CGFloat = (CGFloat(-index) * 5) * shapeProgress * indexProgress
        // Tweak this value to change how far the items spread apart.
        let adjustmentOffset: CGFloat = (CGFloat(index) * (index % 2 == 0 ? 5 : -5)) * shapeProgress * indexProgress
        let stretchProgress: CGFloat = shapeProgress > 0.5 ? (1 - shapeProgress) : shapeProgress
        let itemSize: CGFloat = 100 - (40 * shapeProgress * indexProgress) + adjustmentSize
        let isElevated = Int(frame.itemProgress) == index
        
        return ItemMetrics(
            angle: angle,
            shapeProgress: shapeProgress,
            indexProgress: indexProgress,
            adjustmentOffset: adjustmentOffset,
            stretchProgress: stretchProgress,
            itemSize: itemSize,
            isElevated: isElevated
        )
    }
    
    /// The keyframes of the items: morph into circles, highlight each item in turn, then morph back.
    @KeyframesBuilder<OnBoardingKeyframe>
    func itemKeyframes() -> some Keyframes<OnBoardingKeyframe> {
        KeyframeTrack {
            MoveKeyframe(OnBoardingKeyframe())
            
            SpringKeyframe(
                OnBoardingKeyframe(shapeProgress: 1, rotation: 360),
                duration: 1.2,
                spring: Spring(duration: 1.2, bounce: 0)
            )
            
            for index in 1...8 {
                SpringKeyframe(
                    OnBoardingKeyframe(shapeProgress: 1, itemProgress: CGFloat(index), rotation: 360),
                    duration: index == 8 ? 0.25 : 0.6,
                    spring: Spring(duration: 0.45, bounce: 0)
                )
            }
            
            SpringKeyframe(
                OnBoardingKeyframe(shapeProgress: 0, itemProgress: 8, rotation: 720),
                duration: 1.2,
                spring: Spring(duration: 0.8, bounce: 0)
            )
        }
    }
    
    /// The keyframes of the main rotation: one full turn in six seconds.
    @KeyframesBuilder<CGFloat>
    func mainRotationKeyframes() -> some Keyframes<CGFloat> {
        KeyframeTrack {
            MoveKeyframe(0)
            LinearKeyframe(360, duration: 6)
        }
    }
}
