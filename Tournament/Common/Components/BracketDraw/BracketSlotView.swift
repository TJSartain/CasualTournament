//
//  BracketSlotView.swift
//  Casual Tournament
//

import SwiftUI

/// One competitor's rectangle: a configurable transparent fill and whichever of
/// seed/name/logo/score is available. The bottom-border line is deliberately NOT drawn
/// here — `BracketLinesShape` draws it as part of the same stroke pass as the connectors,
/// so the border and the connector leading out of it are always one continuous line. If
/// this view grows a border of its own, the two will drift apart on screen.
struct BracketSlotView: View {
    let node: BracketSlotNode
    let style: BracketStyle

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: style.cornerRadius)
                .fill(style.slotBackgroundColor)

            content
        }
        .frame(width: node.frame.width, height: node.frame.height)
        .position(x: node.frame.midX, y: node.frame.midY)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var content: some View {
        HStack(spacing: 6) {
            if let seed = node.competitor?.seed {
                Text("\(seed)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 16)
            }
            if let logoName = node.competitor?.logoName {
                Image(logoName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
            }
            Text(displayName)
                .font(.system(size: 13))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(node.competitor == nil ? .secondary : .primary)
            Spacer(minLength: 0)
            if let score = node.competitor?.score {
                Text("\(score)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 8)
    }

    private var displayName: String {
        guard let competitor = node.competitor else { return "TBD" }
        if competitor.isBye { return "Bye" }
        return competitor.name ?? competitor.seed.map { "Seed \($0)" } ?? "TBD"
    }

    private var accessibilityLabel: String {
        displayName + (node.competitor?.score.map { ", score \($0)" } ?? "")
    }
}
