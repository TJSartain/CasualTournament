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

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Every slot's bottom border and every connector are stroked together here,
            // in one shape — see `BracketLinesShape` for why that's load-bearing.
            BracketLinesShape(layout: layout)
                .stroke(style.lineColor, lineWidth: style.lineWidth)

            ForEach(layout.rounds.flatMap { $0 }) { node in
                BracketSlotView(node: node, style: style)
            }
        }
        .frame(width: layout.canvasSize.width, height: layout.canvasSize.height, alignment: .topLeading)
    }
}
