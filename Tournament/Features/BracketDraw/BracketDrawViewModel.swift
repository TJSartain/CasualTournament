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
/// Builds a full double-elimination draw: tapping a live competitor in `layout` asks the
/// View to confirm whether it's recording a win (with a score) or undoing an existing
/// one — see `matchInfo(for:)`, `recordWin(matchID:winner:winnerScore:loserScore:)`, and
/// `undoResult(_:)`. A recorded win drops its loser into the losers bracket and, once
/// both bracket champions are known, feeds the grand final. Which of the three brackets
/// `layout` shows is controlled by `selectedSection`.
@Observable
@MainActor
final class BracketDrawViewModel: BracketInteracting {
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

    /// Whether there's an Elimination bracket at all. Turning this off while the
    /// Elimination section is showing switches back to the Championship bracket,
    /// since there's nothing left to draw there — see `BracketControlsOverlay`, which
    /// hides that segment entirely rather than show an empty canvas.
    var isDoubleElimination = true {
        didSet {
            guard isDoubleElimination != oldValue else { return }
            if isDoubleElimination == false, selectedSection == .losers {
                selectedSection = .winners
            }
            rebuildBrackets()
        }
    }

    /// Irrelevant to single elimination, which never has enough games to determine
    /// 3rd or 4th place at all.
    var thirdPlaceRanking: ThirdPlaceRanking = .thirdAndFourth {
        didSet { rebuildBrackets() }
    }

    private var field: [BracketCompetitor]
    private var results: [BracketMatchID: UUID] = [:]
    private var scores: [BracketMatchID: BracketMatchScore] = [:]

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

    /// Everything the tap-confirmation UI needs about the match a slot belongs to —
    /// read-only, decides nothing. Returns `nil` for anything not eligible to decide:
    /// a bye, an empty slot, a terminal (champion) slot, or a match whose opponent
    /// slot isn't yet a live competitor.
    ///
    /// The Finals bracket redraws the Elimination semifinal/final as fresh slot
    /// instances (same `matchID`, new `id`) so the two brackets read as one connected
    /// picture — see `DoubleEliminationBuilder.LosersTail`. The opponent lookup below
    /// matches by competitor id rather than the tapped node's own id so tapping either
    /// copy of a slot still finds its real opponent instead of (possibly) itself.
    func matchInfo(for node: BracketSlotNode) -> BracketSlotMatchInfo? {
        guard let matchID = node.matchID, let competitor = node.competitor, competitor.isBye == false else { return nil }

        let matchSlots = layout(for: matchID.section).rounds.flatMap { $0 }.filter { $0.matchID == matchID }
        guard matchSlots.count == 2,
              let opponent = matchSlots.first(where: { $0.competitor?.id != competitor.id })?.competitor,
              opponent.isBye == false else { return nil }

        return BracketSlotMatchInfo(matchID: matchID, competitor: competitor, opponent: opponent, hasExistingResult: results[matchID] != nil)
    }

    /// Clears a match's result and score. Every downstream match that depended on this
    /// one — further Championship rounds, the loser's drop into the Elimination
    /// bracket, the grand final/reset — is re-derived from scratch on the next
    /// `rebuildBrackets()` and naturally reverts to undecided, since every builder is
    /// pure: it only trusts a stored result when both of that match's entrants are
    /// still concretely known.
    func undoResult(_ matchID: BracketMatchID) {
        results.removeValue(forKey: matchID)
        scores.removeValue(forKey: matchID)
        rebuildBrackets()
    }

    /// Records `winner` as the winner of `matchID`, overwriting any existing decision
    /// for that match (including one that favored the opponent). The score is optional;
    /// omitting it just leaves the match undecided-by-score while still recording a winner.
    func recordWin(matchID: BracketMatchID, winner: BracketCompetitor, winnerScore: Int?, loserScore: Int?) {
        results[matchID] = winner.id
        if let winnerScore, let loserScore {
            scores[matchID] = BracketMatchScore(winnerScore: winnerScore, loserScore: loserScore)
        } else {
            scores.removeValue(forKey: matchID)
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
        scores.removeAll()
        rebuildBrackets()
    }

    private func rebuildBrackets() {
        brackets = DoubleEliminationBuilder.makeBrackets(
            field: field, results: results, scores: scores, style: style,
            isDoubleElimination: isDoubleElimination, thirdPlaceRanking: thirdPlaceRanking
        )
        results = brackets.appliedResults // drop any result an upstream change made unreachable
        scores = brackets.appliedScores // ...and its score with it
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
