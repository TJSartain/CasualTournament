//
//  BracketCanvasDrawView.swift
//  Casual Tournament
//

import SwiftUI

/// The full bracket drawing, sized to its natural (content) size rather than any
/// screen — every slot and connector positioned in absolute canvas coordinates. Meant to
/// be hosted inside a `ZoomableScrollView`, never directly in a plain `ScrollView`.
struct BracketCanvasDrawView: View {
    let layout: BracketLayout
    let style: BracketStyle
    var onSlotTapped: (BracketSlotNode) -> Void = { _ in }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Every slot's bottom border and every connector are stroked together here,
            // in one shape — see `BracketLinesShape` for why that's load-bearing. Drawn
            // twice: solid lines, then the dashed "if necessary" subset on top.
            BracketLinesShape(layout: layout, provisional: false)
                .stroke(style.lineColor, style: StrokeStyle(lineWidth: style.lineWidth, lineJoin: .miter))

            BracketLinesShape(layout: layout, provisional: true)
                .stroke(
                    style.lineColor.opacity(0.5),
                    style: StrokeStyle(lineWidth: style.lineWidth, lineJoin: .miter, dash: [6, 4])
                )

            ForEach(layout.rounds.flatMap { $0 }) { node in
                BracketSlotView(node: node, style: style, onTap: { onSlotTapped(node) })
            }
        }
        .frame(width: layout.canvasSize.width, height: layout.canvasSize.height, alignment: .topLeading)
    }
}
