//
//  BracketDrawViewModel.swift
//  Casual Tournament
//

import Foundation

/// Drives the standalone bracket-drawing demo. Accepts a competitor list, a bare
/// competitor count, or nothing at all (defaults to 8) — see `BracketDrawBuilder`. The
/// controls overlay edits `competitorCount` directly, which immediately regenerates a
/// placeholder field for that count — editing the count intentionally discards any named
/// competitor list the demo was started with.
@Observable
@MainActor
final class BracketDrawViewModel {
    private(set) var layout: BracketLayout

    var competitorCount: Int {
        didSet {
            let clamped = competitorCount.clamped(to: BracketDrawBuilder.competitorCountRange)
            guard clamped == competitorCount else {
                competitorCount = clamped // re-entrant didSet rebuilds once, with the clamped value
                return
            }
            guard clamped != oldValue else { return }
            rebuildField()
        }
    }

    var style: BracketStyle {
        didSet { rebuildLayout() }
    }

    private var field: [BracketCompetitor]

    init(competitors: [BracketCompetitor]? = nil, competitorCount: Int? = nil, style: BracketStyle = BracketStyle()) {
        let resolvedField: [BracketCompetitor]
        let resolvedCount: Int

        if let competitors, competitors.isEmpty == false {
            resolvedField = BracketDrawBuilder.makeField(from: competitors)
            resolvedCount = competitors.count.clamped(to: BracketDrawBuilder.competitorCountRange)
        } else {
            resolvedCount = (competitorCount ?? BracketDrawBuilder.defaultCompetitorCount)
                .clamped(to: BracketDrawBuilder.competitorCountRange)
            resolvedField = BracketDrawBuilder.makeField(count: resolvedCount)
        }

        field = resolvedField
        self.competitorCount = resolvedCount
        self.style = style
        layout = BracketDrawBuilder.makeLayout(field: resolvedField, style: style)
    }

    private func rebuildField() {
        field = BracketDrawBuilder.makeField(count: competitorCount)
        rebuildLayout()
    }

    private func rebuildLayout() {
        layout = BracketDrawBuilder.makeLayout(field: field, style: style)
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
