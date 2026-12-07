//
//  BracketDrawBuilder.swift
//  Casual Tournament
//

import Foundation

/// Builds a standard left-to-right winner's bracket drawing from a list of competitors,
/// a competitor count, or nothing at all. Pure and stateless — produces a `BracketLayout`
/// with no dependency on SwiftData or any persisted tournament. Reuses
/// `BracketConfiguration`'s seeding math only; none of its double-elimination wiring.
enum BracketDrawBuilder {

    static let defaultCompetitorCount = 8

    /// Bounds for the "number of competitors" control — floored above 1 so there's always
    /// at least a one-match bracket, capped so the canvas can't grow unreasonably huge.
    static let competitorCountRange = 1 ... 128

    // MARK: - Field construction

    /// Pads `competitors` out to the next power of two with byes, placed at standard
    /// seed positions. A competitor's `seed` is used if set; otherwise its position in
    /// the input list (1-based) is treated as its seed.
    static func makeField(from competitors: [BracketCompetitor]) -> [BracketCompetitor] {
        guard competitors.isEmpty == false else { return defaultField() }

        let size = nextPowerOfTwo(competitors.count)
        let seedOrder = BracketConfiguration.seeds(forBracketSize: size)

        var bySeed: [Int: BracketCompetitor] = [:]
        for (index, competitor) in competitors.enumerated() {
            bySeed[competitor.seed ?? index + 1] = competitor
        }

        return seedOrder.map { bySeed[$0] ?? .bye(seed: $0) }
    }

    /// Builds a field of `count` placeholder competitors (seed number only, no names) —
    /// used when only a competitor count is supplied.
    static func makeField(count: Int) -> [BracketCompetitor] {
        let size = nextPowerOfTwo(count)
        let seedOrder = BracketConfiguration.seeds(forBracketSize: size)
        return seedOrder.map { seed in
            seed <= count ? BracketCompetitor(seed: seed) : .bye(seed: seed)
        }
    }

    /// Eight placeholder competitors — used when there's no input at all.
    static func defaultField() -> [BracketCompetitor] {
        makeField(count: defaultCompetitorCount)
    }

    /// The smallest power of two that fits `count`, with a floor of 2 — unlike
    /// `BracketConfiguration.bracketSize(forTeamCount:)`, which floors at 8 for its
    /// double-elimination advancement tables, a drawn single-elimination bracket has no
    /// reason to pad small fields out any further than necessary.
    private static func nextPowerOfTwo(_ count: Int) -> Int {
        var size = 2
        while size < count {
            size *= 2
        }
        return size
    }

    // MARK: - Layout

    /// Lays a single-elimination bracket out left to right with no results applied —
    /// every match beyond round 0 is left undecided. A thin convenience over
    /// `makeWinnersLayout(field:results:section:style:)` for callers that only need a
    /// plain drawing (and the geometry tests that pin down its shape).
    static func makeLayout(field: [BracketCompetitor], style: BracketStyle) -> BracketLayout {
        makeWinnersLayout(field: field, style: style).layout
    }

    /// Lays every round out left to right. Round 0 holds the actual field, evenly
    /// spaced; each later round's slot sits at the vertical midpoint of its two
    /// feeders' bottom borders, which is what gives the drawing its standard stair-step
    /// connector shape. `results` supplies the winner's id for any match the caller has
    /// decided; a match is only resolved from `results` when both entrants are live
    /// (non-bye) competitors — bye matches always auto-advance regardless.
    ///
    /// Also returns every match's loser (including byes, which "lose" as a bye), keyed
    /// by the same `BracketMatchID` the winner slot carries — this is how
    /// `DoubleEliminationBuilder` seeds the losers bracket's drop-in slots.
    ///
    /// `startingGameNumber` lets a caller building a full double-elimination draw
    /// continue one global sequence across all three brackets instead of each
    /// restarting at 1 — see `gameNumbers`/`nextGameNumber` in the return value.
    static func makeWinnersLayout(
        field: [BracketCompetitor],
        results: [BracketMatchID: UUID] = [:],
        scores: [BracketMatchID: BracketMatchScore] = [:],
        section: BracketSection = .winners,
        startingGameNumber: Int = 1,
        style: BracketStyle
    ) -> (
        layout: BracketLayout,
        losers: [BracketMatchID: BracketCompetitor?],
        appliedResults: [BracketMatchID: UUID],
        appliedScores: [BracketMatchID: BracketMatchScore],
        gameNumbers: [BracketMatchID: Int],
        nextGameNumber: Int
    ) {
        guard field.count >= 2, (field.count & (field.count - 1)) == 0 else {
            return (.empty, [:], [:], [:], [:], startingGameNumber)
        }

        let roundCount = field.count.trailingZeroBitCount + 1 // +1 for the champion round

        var gameNumbers: [BracketMatchID: Int] = [:]
        var nextNumber = startingGameNumber
        func number(for matchID: BracketMatchID) -> Int {
            if let existing = gameNumbers[matchID] { return existing }
            let assigned = nextNumber
            gameNumbers[matchID] = assigned
            nextNumber += 1
            return assigned
        }

        var firstRoundNodes: [BracketSlotNode] = []
        var previousBottoms: [CGFloat] = []
        for (index, competitor) in field.enumerated() {
            let top = style.canvasMargin + CGFloat(index) * (style.slotHeight + style.verticalSpacing)
            let frame = CGRect(x: style.canvasMargin, y: top, width: style.slotWidth, height: style.slotHeight)
            let matchID = BracketMatchID(section: section, column: 0, index: index / 2)
            firstRoundNodes.append(BracketSlotNode(
                id: UUID(), round: 0, indexInRound: index, competitor: competitor, frame: frame,
                matchID: matchID, matchLabel: "\(number(for: matchID))"
            ))
            previousBottoms.append(frame.maxY)
        }

        var rounds: [[BracketSlotNode]] = [firstRoundNodes]
        var connectors: [BracketConnector] = []
        var previousNodes = firstRoundNodes
        var losers: [BracketMatchID: BracketCompetitor?] = [:]
        var appliedResults: [BracketMatchID: UUID] = [:]
        var appliedScores: [BracketMatchID: BracketMatchScore] = [:]

        for round in 1 ..< roundCount {
            let x = style.canvasMargin + CGFloat(round) * (style.slotWidth + style.horizontalSpacing)
            var nodes: [BracketSlotNode] = []
            var bottoms: [CGFloat] = []

            for index in 0 ..< (previousBottoms.count / 2) {
                let topFeeder = previousNodes[index * 2]
                let bottomFeeder = previousNodes[index * 2 + 1]
                let topFeederBottom = previousBottoms[index * 2]
                let bottomFeederBottom = previousBottoms[index * 2 + 1]
                let destinationBottom = (topFeederBottom + bottomFeederBottom) / 2

                let feederMatchID = BracketMatchID(section: section, column: round - 1, index: index)
                let decision = decideMatch(top: topFeeder.competitor, bottom: bottomFeeder.competitor, matchID: feederMatchID, results: results)
                losers[feederMatchID] = decision.loser
                if decision.usedResult, let winnerID = results[feederMatchID] {
                    appliedResults[feederMatchID] = winnerID
                }
                // The feeders already live in `rounds`, appended on a prior iteration (or
                // as the initial field, for round 1) — update their outcome (and, if
                // recorded, their score) in place now that their match is decided.
                let topOutcome = outcome(of: topFeeder.competitor, decision: decision)
                let bottomOutcome = outcome(of: bottomFeeder.competitor, decision: decision)
                rounds[round - 1][index * 2].outcome = topOutcome
                rounds[round - 1][index * 2 + 1].outcome = bottomOutcome
                if decision.usedResult, let matchScore = scores[feederMatchID] {
                    rounds[round - 1][index * 2].competitor?.score = topOutcome == .won ? matchScore.winnerScore : matchScore.loserScore
                    rounds[round - 1][index * 2 + 1].competitor?.score = bottomOutcome == .won ? matchScore.winnerScore : matchScore.loserScore
                    appliedScores[feederMatchID] = matchScore
                }

                let frame = CGRect(x: x, y: destinationBottom - style.slotHeight, width: style.slotWidth, height: style.slotHeight)
                let destinationMatchID = round < roundCount - 1 ? BracketMatchID(section: section, column: round, index: index / 2) : nil
                nodes.append(BracketSlotNode(
                    id: UUID(), round: round, indexInRound: index, competitor: decision.winner, frame: frame,
                    matchID: destinationMatchID, matchLabel: destinationMatchID.map { "\(number(for: $0))" },
                    placeholder: decision.winner == nil ? "Winner of Game \(number(for: feederMatchID))" : nil
                ))
                bottoms.append(destinationBottom)

                connectors.append(BracketConnector(
                    topFeederBottom: CGPoint(x: topFeeder.frame.maxX, y: topFeederBottom),
                    bottomFeederBottom: CGPoint(x: bottomFeeder.frame.maxX, y: bottomFeederBottom),
                    destinationBottom: CGPoint(x: frame.minX, y: destinationBottom),
                    matchLabel: "\(number(for: feederMatchID))"
                ))
            }

            rounds.append(nodes)
            previousNodes = nodes
            previousBottoms = bottoms
        }

        let width = style.canvasMargin * 2 + CGFloat(roundCount) * style.slotWidth + CGFloat(roundCount - 1) * style.horizontalSpacing
        let height = style.canvasMargin * 2 + CGFloat(field.count) * style.slotHeight + CGFloat(field.count - 1) * style.verticalSpacing

        let layout = BracketLayout(rounds: rounds, connectors: connectors, canvasSize: CGSize(width: width, height: height))
        return (layout, losers, appliedResults, appliedScores, gameNumbers, nextNumber)
    }

    /// A bye auto-advances its opponent with no score; two live competitors need a
    /// decided `results` entry (matching one of their ids) to produce a winner, and
    /// two TBD/undecided competitors leave both the winner and loser undetermined.
    /// `usedResult` is true only when the winner came from a live-vs-live `results`
    /// lookup — callers use it to prune stale entries from a stored results dictionary.
    static func decideMatch(
        top: BracketCompetitor?,
        bottom: BracketCompetitor?,
        matchID: BracketMatchID,
        results: [BracketMatchID: UUID]
    ) -> (winner: BracketCompetitor?, loser: BracketCompetitor?, usedResult: Bool) {
        switch (top, bottom) {
        case let (.some(top), .some(bottom)) where top.isBye && bottom.isBye:
            return (.bye(), .bye(), false)
        case let (.some(top), .some(bottom)) where top.isBye:
            return (bottom, top, false)
        case let (.some(top), .some(bottom)) where bottom.isBye:
            return (top, bottom, false)
        case let (.some(top), .some(bottom)):
            guard let winnerID = results[matchID] else { return (nil, nil, false) }
            if winnerID == top.id { return (top, bottom, true) }
            if winnerID == bottom.id { return (bottom, top, true) }
            return (nil, nil, false)
        default:
            return (nil, nil, false)
        }
    }

    /// Whether `competitor` was the winner or loser of a already-`decideMatch`-resolved
    /// match — drives the bold/dim styling that distinguishes a decided result from one
    /// still awaiting a tap. Shared by the winners-bracket loop above and by
    /// `DoubleEliminationBuilder`'s losers-bracket and finals loops.
    static func outcome(
        of competitor: BracketCompetitor?,
        decision: (winner: BracketCompetitor?, loser: BracketCompetitor?, usedResult: Bool)
    ) -> SlotOutcome {
        guard let competitor else { return .undecided }
        if let winner = decision.winner, winner.id == competitor.id { return .won }
        if let loser = decision.loser, loser.id == competitor.id { return .lost }
        return .undecided
    }
}
