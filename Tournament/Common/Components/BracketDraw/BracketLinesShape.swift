//
//  BracketLinesShape.swift
//  Casual Tournament
//

import SwiftUI

/// Every line in a `BracketLayout` — each slot's own bottom border plus every connector
/// between rounds — drawn as one combined path and stroked in a single pass. This is
/// deliberate: a slot's bottom border and the connector stub leading out of it must be
/// visually one continuous line, and the only way to guarantee that (regardless of how
/// slot rendering evolves) is to never let them be drawn by two different code paths with
/// two different stroke/fill conventions. Don't reintroduce a per-slot border inside
/// `BracketSlotView` — add any new border styling here instead.
struct BracketLinesShape: Shape {
    let layout: BracketLayout

    func path(in rect: CGRect) -> Path {
        var path = Path()

        for node in layout.rounds.flatMap({ $0 }) {
            path.move(to: CGPoint(x: node.frame.minX, y: node.frame.maxY))
            path.addLine(to: CGPoint(x: node.frame.maxX, y: node.frame.maxY))
        }

        for connector in layout.connectors {
            let midX = (connector.topFeederBottom.x + connector.destinationBottom.x) / 2

            path.move(to: connector.topFeederBottom)
            path.addLine(to: CGPoint(x: midX, y: connector.topFeederBottom.y))

            path.move(to: connector.bottomFeederBottom)
            path.addLine(to: CGPoint(x: midX, y: connector.bottomFeederBottom.y))

            path.move(to: CGPoint(x: midX, y: connector.topFeederBottom.y))
            path.addLine(to: CGPoint(x: midX, y: connector.bottomFeederBottom.y))

            path.move(to: CGPoint(x: midX, y: connector.destinationBottom.y))
            path.addLine(to: connector.destinationBottom)
        }

        return path
    }
}
