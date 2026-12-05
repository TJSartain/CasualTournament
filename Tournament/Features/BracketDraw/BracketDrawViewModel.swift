//
//  BracketDrawViewModel.swift
//  Casual Tournament
//

import Foundation

/// Drives the standalone bracket-drawing demo. Accepts a competitor list, a bare
/// competitor count, or nothing at all (defaults to 8) — see `BracketDrawBuilder`. The
/// controls overlay edits `competitorCount` directly, which immediately regenerates a
/// placeholder field for that count — editing the count intentionally discards any named
/// competitor list the demo was started with, and clears every decided result.
///
/// Builds a full double-elimination draw: tapping a live competitor in `layout` (via
/// `competitorTapped(_:)`) decides that match, which drops its loser into the losers
/// bracket and, once both bracket champions are known, feeds the grand final. Which of
/// the three brackets `layout` shows is controlled by `selectedSection`.
@Observable
@MainActor
final class BracketDrawViewModel {
    var selectedSection: BracketSection = .winners

    private(set) var brackets: DoubleEliminationBrackets

    var layout: BracketLayout {
        switch selectedSection {
        case .winners: brackets.winners
        case .losers: brackets.losers
        case .finals: brackets.finals
        }
    }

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
        didSet { rebuildBrackets() }
    }

    private var field: [BracketCompetitor]
    private var results: [BracketMatchID: UUID] = [:]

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
        brackets = DoubleEliminationBuilder.makeBrackets(field: resolvedField, results: [:], style: style)
    }

    // MARK: - Intent methods

    /// Decides `node`'s match in favor of its competitor — tapping the same winner
    /// again undoes the result. No-ops for a bye, a not-yet-populated slot, a terminal
    /// (champion) slot, or a match whose opponent slot isn't yet a live competitor.
    func competitorTapped(_ node: BracketSlotNode) {
        guard let matchID = node.matchID, let competitor = node.competitor, competitor.isBye == false else { return }

        let matchSlots = layout(for: matchID.section).rounds.flatMap { $0 }.filter { $0.matchID == matchID }
        guard matchSlots.count == 2,
              let opponent = matchSlots.first(where: { $0.id != node.id })?.competitor,
              opponent.isBye == false else { return }

        if results[matchID] == competitor.id {
            results.removeValue(forKey: matchID)
        } else {
            results[matchID] = competitor.id
        }
        rebuildBrackets()
    }

    // MARK: - Private

    private func layout(for section: BracketSection) -> BracketLayout {
        switch section {
        case .winners: brackets.winners
        case .losers: brackets.losers
        case .finals: brackets.finals
        }
    }

    private func rebuildField() {
        field = BracketDrawBuilder.makeField(count: competitorCount)
        results.removeAll()
        rebuildBrackets()
    }

    private func rebuildBrackets() {
        brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: style)
        results = brackets.appliedResults // drop any result an upstream change made unreachable
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
