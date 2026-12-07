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
/// An inset accent ring marks which slots are currently tappable. The match/game number
/// itself isn't drawn here — see `BracketCanvasDrawView`, which tucks it beside each
/// connector's T-junction instead, vertically centered between the two feeder slots.
struct BracketSlotView: View {
    let node: BracketSlotNode
    let style: BracketStyle
    var onTap: () -> Void = {}

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: style.cornerRadius)
                .fill(style.slotBackgroundColor)

            if isInteractive {
                // Inset so this never shares a pixel row with the bottom border
                // `BracketLinesShape` strokes at the exact frame edge — see that type's
                // doc comment on why a slot must never draw its own edge-aligned border.
                RoundedRectangle(cornerRadius: style.cornerRadius)
                    .strokeBorder(AppColors.accent.opacity(0.6), lineWidth: 1)
                    .padding(1.5)
            }

            content
        }
        .frame(width: node.frame.width, height: node.frame.height)
        // contentShape/onTapGesture must come before .position() below — position()
        // reports an expanded, flexible size to its ZStack parent so it doesn't
        // constrain the stack's own sizing, and any modifier added after it (like a
        // hit-testing shape) binds to that expanded bounding box instead of this
        // view's real, small frame. Every slot ended up sharing one giant, identical
        // hit region — and therefore all taps silently resolved to whichever slot won
        // that overlap — until this ordering was fixed.
        .contentShape(Rectangle())
        .onTapGesture {
            guard isInteractive else { return }
            onTap()
        }
        .position(x: node.frame.midX, y: node.frame.midY)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isInteractive ? .isButton : [])
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(isInteractive ? "Double tap to advance this competitor" : "")
    }

    private var isInteractive: Bool {
        node.matchID != nil && node.competitor?.isBye == false
    }

    /// The small seed badge is only worth showing where it's the one place that seed
    /// originates — round 0 of the winners or losers bracket. From there on, the same
    /// competitor (and its seed) just keeps reappearing as it advances, and repeating
    /// the badge every round adds noise without new information. Never shown in the
    /// finals, whose "round 0" is the grand final, not a bracket's opening round.
    private var showsSeed: Bool {
        node.round == 0 && node.matchID?.section != .finals
    }

    private var content: some View {
        HStack(spacing: 6) {
            if showsSeed, let seed = node.competitor?.seed {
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
