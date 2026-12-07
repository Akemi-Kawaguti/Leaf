//
//  OnBoardingView.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

struct OnBoardingView: View {
    @Binding var trigger: Bool
    @State private var viewModel: OnBoardingViewModel

    init(trigger: Binding<Bool>, @OnBoardingBuilder items: () -> [OnBoardingItem]) {
        self._trigger = trigger
        _viewModel = State(initialValue: OnBoardingViewModel(items: items(), trigger: trigger.wrappedValue))
    }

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
        .onChange(of: trigger) { _, newValue in
            viewModel.trigger = newValue
        }
    }

    @ViewBuilder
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
                Image(systemName: item.symbol)
                    .font(.body)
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

/* QUANDO FOR USAR, AI SIM ATRIBUI ICONE E COR
 @State private var trigger = false

 NavigationStack {
     VStack(spacing: 24) {
         OnBoardingView(trigger: $trigger) {
             OnBoardingItem(symbol: "suit.heart.fill", background: .red)
             OnBoardingItem(symbol: "bed.double", background: .indigo)
             OnBoardingItem(symbol: "figure.walk", background: .orange)
             OnBoardingItem(symbol: "brain.head.profile", background: .cyan)
             OnBoardingItem(symbol: "ear", background: .green)
             OnBoardingItem(symbol: "figure", background: .purple)
             OnBoardingItem(symbol: "apple.logo", background: .blue)
         }

         Button("Trigger Effect") {
             trigger.toggle()
         }
         .buttonStyle(.borderedProminent)
     }
 }
 */
