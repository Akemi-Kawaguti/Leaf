//
//  OnBoardingKeyframe.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI
import Observation

@Animatable
struct OnBoardingKeyframe: Sendable {
    var shapeProgress: CGFloat = 0
    var itemProgress: CGFloat = 0
    var rotation: CGFloat = 0
}

struct ItemMetrics {
    let angle: CGFloat
    let shapeProgress: CGFloat
    let indexProgress: CGFloat
    let adjustmentOffset: CGFloat
    let stretchProgress: CGFloat
    let itemSize: CGFloat
    let isElevated: Bool
}

@Observable
@MainActor
final class OnBoardingViewModel {
    var trigger: Bool = false
    let items: [OnBoardingItem]
    
    init(items: [OnBoardingItem], trigger: Bool = false) {
        self.items = items
        self.trigger = trigger
    }
    
    func toggleTrigger() {
        trigger.toggle()
    }
    
    func metrics(for item: OnBoardingItem, frame: OnBoardingKeyframe) -> ItemMetrics {
        let index = items.firstIndex(where: { $0.id == item.id }) ?? 0
        let count = max(items.count, 1)
        let angle = (360 / CGFloat(count)) * CGFloat(index)
        
        let shapeProgress = frame.shapeProgress
        let indexProgress = 1 - max(1 - abs(frame.itemProgress - CGFloat(index + 1)), 0)
        
        let adjustmentSize: CGFloat = (CGFloat(-index) * 5) * shapeProgress * indexProgress
        // Aqui pode ser customizado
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
    
    @KeyframesBuilder<CGFloat>
    func mainRotationKeyframes() -> some Keyframes<CGFloat> {
        KeyframeTrack {
            MoveKeyframe(0)
            LinearKeyframe(360, duration: 6)
        }
    }
}
