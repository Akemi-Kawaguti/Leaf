//
//  TriangleToCircle.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//


import SwiftUI

/// A shape that morphs from a triangle with rounded corners into a circle.
@Animatable
struct TriangleToCircle: Shape {
    /// The morph progress, from `0` (triangle) to `1` (circle). Values outside that range are clamped.
    var progress: CGFloat
    /// The corner radius of the triangle when `progress` is `0`.
    @AnimatableIgnored var cornerRadius: CGFloat = 30

    /// The shape between a triangle and a circle for the current `progress`.
    nonisolated func path(in rect: CGRect) -> Path {
        let p = max(0, min(1, progress))
        let shortestSide = min(rect.width, rect.height)
        let initialRadius = min(cornerRadius, shortestSide / 4)
        let currentRadius = initialRadius + (shortestSide / 2 - initialRadius) * p

        // Centers of the 3 corners of the initial triangle (clockwise on screen).
        let baseCenters = [
            CGPoint(x: rect.minX + initialRadius, y: rect.minY + initialRadius),
            CGPoint(x: rect.maxX - initialRadius, y: rect.minY + initialRadius),
            CGPoint(x: rect.midX, y: rect.maxY - initialRadius)
        ]
        let middle = CGPoint(x: rect.midX, y: rect.midY)

        // The centers move toward the middle. At p = 1 they meet at one point, which draws a circle.
        let centers = baseCenters.map { c in
            CGPoint(
                x: middle.x + (c.x - middle.x) * (1 - p),
                y: middle.y + (c.y - middle.y) * (1 - p)
            )
        }

        var path = Path()
        let steps = 40
        var isFirst = true

        for index in 0..<3 {
            let previous = baseCenters[(index + 2) % 3]
            let current = baseCenters[index]
            let next = baseCenters[(index + 1) % 3]

            // Angles of the outward normals of the incoming and outgoing edges.
            let startAngle = atan2(current.y - previous.y, current.x - previous.x) - .pi / 2
            var endAngle = atan2(next.y - current.y, next.x - current.x) - .pi / 2
            while endAngle < startAngle { endAngle += 2 * .pi }

            let center = centers[index]
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let angle = startAngle + (endAngle - startAngle) * t
                let point = CGPoint(
                    x: center.x + currentRadius * cos(angle),
                    y: center.y + currentRadius * sin(angle)
                )
                if isFirst {
                    path.move(to: point)
                    isFirst = false
                } else {
                    path.addLine(to: point)
                }
            }
        }

        path.closeSubpath()
        return path
    }
}
