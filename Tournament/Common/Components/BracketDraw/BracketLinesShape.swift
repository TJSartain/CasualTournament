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
///
/// `provisional` selects which subset to draw — `false` for the normal solid lines,
/// `true` for lines belonging to a match that isn't guaranteed to be played (the finals
/// bracket-reset game), which the caller strokes dashed instead. Draw both: a layout's
/// lines are never all one or the other.
struct BracketLinesShape: Shape {
    let layout: BracketLayout
    var provisional: Bool = false

    func path(in rect: CGRect) -> Path {
        var path = Path()

        for node in layout.rounds.flatMap({ $0 }) where node.isProvisional == provisional {
            path.move(to: CGPoint(x: node.frame.minX, y: node.frame.maxY))
            path.addLine(to: CGPoint(x: node.frame.maxX, y: node.frame.maxY))
        }

        for connector in layout.connectors where connector.isProvisional == provisional {
            let midX = (connector.topFeederBottom.x + connector.destinationBottom.x) / 2

            // One continuous subpath for the stair-step bar — the stub out of the top
            // feeder, the vertical bar, and the stub into the bottom feeder — so
            // `lineJoin` miters both corners. Drawing these as three separate
            // move/addLine pairs (as this used to) leaves a half-line-width notch at
            // each corner, since a butt-capped line end is squared off to its own
            // direction rather than mitered against the next segment.
            path.move(to: connector.topFeederBottom)
            path.addLine(to: CGPoint(x: midX, y: connector.topFeederBottom.y))
            path.addLine(to: CGPoint(x: midX, y: connector.bottomFeederBottom.y))
            path.addLine(to: connector.bottomFeederBottom)

            // The destination stub branches off the bar's midpoint — a T, not a
            // corner — so a separate subpath here is already seamless against the bar
            // it starts from.
            path.move(to: CGPoint(x: midX, y: connector.destinationBottom.y))
            path.addLine(to: connector.destinationBottom)
        }

        return path
    }
}
