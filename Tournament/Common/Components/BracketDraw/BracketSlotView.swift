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
///
/// Tapping a live (non-bye), populated slot with a match to play calls `onTap` — see
/// `BracketDrawViewModel.competitorTapped(_:)` for what that does. Slots with nothing to
/// decide (TBD, a bye, or a terminal champion slot) render the same but don't respond.
struct BracketSlotView: View {
    let node: BracketSlotNode
    let style: BracketStyle
    var onTap: () -> Void = {}

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: style.cornerRadius)
                .fill(style.slotBackgroundColor)

            content
        }
        .frame(width: node.frame.width, height: node.frame.height)
        .position(x: node.frame.midX, y: node.frame.midY)
        .contentShape(Rectangle())
        .onTapGesture {
            guard isInteractive else { return }
            onTap()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isInteractive ? .isButton : [])
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(isInteractive ? "Double tap to advance this competitor" : "")
    }

    private var isInteractive: Bool {
        node.matchID != nil && node.competitor?.isBye == false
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
                .font(.system(size: 13, weight: node.outcome == .won ? .semibold : .regular))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(textColor)
            Spacer(minLength: 0)
            if let score = node.competitor?.score {
                Text("\(score)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 8)
    }

    private var textColor: HierarchicalShapeStyle {
        switch node.outcome {
        case .lost: .tertiary
        case .won, .undecided: node.competitor == nil ? .secondary : .primary
        }
    }

    private var displayName: String {
        guard let competitor = node.competitor else { return node.placeholder ?? "TBD" }
        if competitor.isBye { return "Bye" }
        return competitor.name ?? competitor.seed.map { "Seed \($0)" } ?? "TBD"
    }

    private var accessibilityLabel: String {
        var label = displayName + (node.competitor?.score.map { ", score \($0)" } ?? "")
        switch node.outcome {
        case .won: label += ", won"
        case .lost: label += ", eliminated"
        case .undecided: break
        }
        return label
    }
}
