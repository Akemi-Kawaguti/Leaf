//
//  OnBoardingView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

/// A keyframe animation of seven items that turn from triangles into circles and rotate around a center.
///
/// Declare the items with ``OnBoardingBuilder``, which requires exactly seven:
///
/// ```swift
/// OnBoardingView(trigger: $trigger) {
///     OnBoardingItem(symbol: "Pet", background: .pink)
///     // Six more items.
/// }
/// ```
struct OnBoardingView: View {
    /// Toggle to play the animation once.
    @Binding var trigger: Bool
    @State private var viewModel: OnBoardingViewModel
    private let autoStart: Bool
    private let loop: Bool
    private let loopInterval: Duration

    /// Creates the animation.
    ///
    /// - Parameters:
    ///   - trigger: A binding that plays the animation each time its value changes.
    ///   - autoStart: Whether the animation starts on its own when the view appears.
    ///   - loop: Whether the animation repeats after `loopInterval`. Only applies with `autoStart`.
    ///   - loopInterval: The time between two plays of the animation.
    ///   - items: The seven items to animate.
    init(
        trigger: Binding<Bool> = .constant(false),
        autoStart: Bool = true,
        loop: Bool = true,
        loopInterval: Duration = .seconds(7.2),
        @OnBoardingBuilder items: () -> [OnBoardingItem]
    ) {
        self._trigger = trigger
        self.autoStart = autoStart
        self.loop = loop
        self.loopInterval = loopInterval
        _viewModel = State(
            initialValue: OnBoardingViewModel(
                items: items(),
                trigger: trigger.wrappedValue
            )
        )
    }

    /// The animation and the text.
    var body: some View {
        KeyframeAnimator(initialValue: CGFloat.zero, trigger: viewModel.trigger) { mainRotation in
            KeyframeAnimator(initialValue: OnBoardingKeyframe(), trigger: viewModel.trigger) { frame in
                animationView(frame: frame, mainRotation: mainRotation)
            } keyframes: { _ in
                viewModel.itemKeyframes()
            }
        } keyframes: { _ in
            viewModel.mainRotationKeyframes()
        }
        .frame(width: 300, height: 300)
        .task(id: autoStart) {
            guard autoStart else { return }

            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            viewModel.trigger.toggle()
            trigger = viewModel.trigger

            guard loop else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: loopInterval)
                guard !Task.isCancelled else { return }
                viewModel.trigger.toggle()
                trigger = viewModel.trigger
            }
        }
        .onChange(of: trigger) { _, newValue in
            viewModel.trigger = newValue
        }
    }

    @ViewBuilder
    /// Draws every item for the current frame, rotated by the main rotation.
    private func animationView(frame: OnBoardingKeyframe, mainRotation: CGFloat) -> some View {
        ZStack {
            ForEach(viewModel.items) { item in
                itemView(mainRotation: mainRotation, item: item, frame: frame)
            }
        }
        .compositingGroup()
        .rotationEffect(.degrees(mainRotation))
    }

    @ViewBuilder
    /// Draws one item: its shape, its icon, and the transforms computed by ``OnBoardingViewModel/metrics(for:frame:)``.
    private func itemView(
        mainRotation: CGFloat,
        item: OnBoardingItem,
        frame: OnBoardingKeyframe
    ) -> some View {
        let metrics = viewModel.metrics(for: item, frame: frame)

        TriangleToCircle(progress: metrics.shapeProgress)
            .fill(item.background)
            .frame(width: metrics.itemSize, height: metrics.itemSize)
            .scaleEffect(x: 1 + (2 * metrics.stretchProgress))
            .overlay(alignment: .bottom) {
                Image(item.symbol)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(item.tint)
                    .rotationEffect(.degrees(-mainRotation))
                    .scaleEffect(min(metrics.itemSize / 50, 1))
                    .scaleEffect(1 + (1 - metrics.indexProgress))
                    .rotationEffect(.degrees(-metrics.angle))
                    .offset(y: -12 * (1 - metrics.shapeProgress))
                    .visualEffect { content, proxy in
                        let offset = -(metrics.itemSize - proxy.size.height) / 2
                        return content
                            .offset(y: offset * metrics.shapeProgress)
                    }
            }
            .compositingGroup()
            .offset(y: -90 * metrics.indexProgress)
            .rotationEffect(.degrees(metrics.angle))
            .offset(y: metrics.adjustmentOffset)
            .rotationEffect(.degrees(frame.rotation))
            .zIndex(metrics.isElevated ? 1000 : 1)
    }
}
