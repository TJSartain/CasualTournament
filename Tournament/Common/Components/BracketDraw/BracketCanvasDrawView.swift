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
            // in one shape — see `BracketLinesShape` for why that's load-bearing.
            BracketLinesShape(layout: layout)
                .stroke(style.lineColor, style: StrokeStyle(lineWidth: style.lineWidth, lineJoin: .miter))

            ForEach(layout.rounds.flatMap { $0 }) { node in
                BracketSlotView(node: node, style: style, onTap: { onSlotTapped(node) })
            }

            // Each match's label, tucked just left of the T-junction where its
            // destination stub meets the vertical bar — far enough left to clear the
            // bar itself, and vertically centered on `destinationBottom.y`, which is
            // exactly centered between the two feeders' bottom borders by construction
            // (see `BracketConnector.matchLabel`). A purely decorative advancement line
            // (not a real game) has no label.
            ForEach(Array(layout.connectors.enumerated()), id: \.offset) { _, connector in
                if let matchLabel = connector.matchLabel {
                    Text(matchLabel)
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(style.lineColor.opacity(0.6))
                        .fixedSize()
                        .position(x: connectorLabelX(connector), y: connector.destinationBottom.y)
                        .accessibilityHidden(true)
                }
            }

            if let finalResults = layout.finalResults {
                BracketFinalResultsView(results: finalResults, style: style)
                    .frame(width: finalResults.frame.width, height: finalResults.frame.height)
                    .position(x: finalResults.frame.midX, y: finalResults.frame.midY)
            }
        }
        .frame(width: layout.canvasSize.width, height: layout.canvasSize.height, alignment: .topLeading)
    }

    private func connectorLabelX(_ connector: BracketConnector) -> CGFloat {
        let midX = (connector.topFeederBottom.x + connector.destinationBottom.x) / 2
        return midX - 16
    }
}
