//
//  GameConnectorView.swift
//  Casual Tournament
//

import SwiftUI

enum GameConnectorState {
    case normal
    case optional
    case hidden
}

/// The bracket "connector" lines framing a game, plus its number — ported from the
/// legacy `GameView.draw(_:)`. A normal game draws three sides (top/right/bottom); an
/// optional (bracket-reset) game draws a dashed right/bottom only, matching the legacy
/// two-path draw (solid top always, then the state-dependent remainder).
///
/// The solid and dashed strokes are two different `context.stroke` calls — they have to
/// be, since they use different dash patterns — so they can't share a single mitered
/// corner the way one continuous `Path` can. `.square` line caps close that gap: each
/// stroke's rectangle extends half a line width past its own butt end, which is exactly
/// enough to cover the sliver the other stroke's corner would otherwise leave bare.
struct GameConnectorView: View {
    let number: Int
    let state: GameConnectorState

    var body: some View {
        Canvas { context, size in
            guard state != .hidden else { return }

            let left = CGFloat(0)
            let right = size.width - 0.5
            let top = CGFloat(0.5)
            let bottom = size.height - 0.5

            var solid = Path()
            solid.move(to: CGPoint(x: left, y: top))
            solid.addLine(to: CGPoint(x: right, y: top))
            if state == .normal {
                solid.addLine(to: CGPoint(x: right, y: bottom))
                solid.addLine(to: CGPoint(x: left, y: bottom))
            }
            context.stroke(solid, with: .color(AppColors.accent), style: StrokeStyle(lineWidth: 1, lineCap: .square, lineJoin: .miter))

            if state == .optional {
                var dashed = Path()
                dashed.move(to: CGPoint(x: right, y: top))
                dashed.addLine(to: CGPoint(x: right, y: bottom))
                dashed.addLine(to: CGPoint(x: left, y: bottom))
                context.stroke(
                    dashed,
                    with: .color(AppColors.optionalLine),
                    style: StrokeStyle(lineWidth: 1, lineCap: .square, lineJoin: .miter, dash: [5, 3])
                )
            }

            context.draw(
                Text("\(number)").font(.system(size: 14)).foregroundStyle(.gray),
                at: CGPoint(x: size.width / 2, y: size.height / 2)
            )
        }
        // Purely decorative — team badges straddle its edges and must remain tappable.
        .allowsHitTesting(false)
    }
}
