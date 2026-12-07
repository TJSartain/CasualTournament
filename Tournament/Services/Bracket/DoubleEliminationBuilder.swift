//
//  DoubleEliminationBuilder.swift
//  Casual Tournament
//

import Foundation

/// The three small brackets a double-elimination draw is made of, plus the subset of
/// the caller's results that were actually consulted to produce them. Any result the
/// caller stored for a match that's no longer reachable — because an earlier result it
/// depended on changed — is silently dropped from `appliedResults`, which is how the
/// view model prunes stale taps after a re-decision.
struct DoubleEliminationBrackets: Equatable {
    let winners: BracketLayout
    let losers: BracketLayout
    let finals: BracketLayout
    let appliedResults: [BracketMatchID: UUID]
    let appliedScores: [BracketMatchID: BracketMatchScore]

    static let empty = DoubleEliminationBrackets(
        winners: .empty, losers: .empty, finals: .empty, appliedResults: [:], appliedScores: [:]
    )
}

/// Builds a full double-elimination draw — Championship bracket, Elimination bracket,
/// and the connected Finals (grand-final/bracket-reset) — from a single-elimination
/// `field` (see `BracketDrawBuilder.makeField`) plus the decided results so far. Pure
/// and stateless, like `BracketDrawBuilder`; every match is re-derived from `field` and
/// `results` on every call rather than incrementally updated.
enum DoubleEliminationBuilder {

    static func makeBrackets(
        field: [BracketCompetitor],
        results: [BracketMatchID: UUID],
        scores: [BracketMatchID: BracketMatchScore] = [:],
        style: BracketStyle,
        isDoubleElimination: Bool = true,
        thirdPlaceRanking: ThirdPlaceRanking = .thirdAndFourth
    ) -> DoubleEliminationBrackets {
        guard field.count >= 2, (field.count & (field.count - 1)) == 0 else {
            return .empty
        }

        let winners = BracketDrawBuilder.makeWinnersLayout(field: field, results: results, scores: scores, section: .winners, style: style)

        guard isDoubleElimination else {
            // No Elimination bracket at all — the Finals page just redraws the
            // Championship bracket's own last two rounds (semifinals, then the
            // final). Every match shown there was already decided by `winners`, so
            // there's nothing new to apply from `results`/`scores`.
            let finals = makeSingleEliminationFinalsLayout(winnersLayout: winners.layout, style: style)
            return DoubleEliminationBrackets(
                winners: winners.layout, losers: .empty, finals: finals,
                appliedResults: winners.appliedResults, appliedScores: winners.appliedScores
            )
        }

        let losers = makeLosersLayout(
            field: field, winnersLosers: winners.losers, results: results, scores: scores, style: style,
            winnersGameNumbers: winners.gameNumbers
        )
        let winnersChampion = winners.layout.rounds.last?.first?.competitor
        // The Championship bracket's own final — its last real match, two rounds
        // before the champion-only terminal node — redrawn in the Finals bracket so it
        // visually connects to the Elimination final. See `LosersTail` for the
        // Elimination side's equivalent.
        let championshipFinalSlots = winners.layout.rounds[winners.layout.rounds.count - 2]
        let finals = makeFinalsLayout(
            winnersChampion: winnersChampion, losersChampion: losers.champion, results: results, scores: scores, style: style,
            startingGameNumber: winners.nextGameNumber,
            championshipFinalSlots: championshipFinalSlots,
            losersTail: losers.tail,
            losersSemifinalLoser: losers.semifinalLoser,
            losersFinalLoser: losers.finalLoser,
            thirdPlaceRanking: thirdPlaceRanking
        )

        let appliedResults = winners.appliedResults
            .merging(losers.appliedResults) { current, _ in current }
            .merging(finals.appliedResults) { current, _ in current }
        let appliedScores = winners.appliedScores
            .merging(losers.appliedScores) { current, _ in current }
            .merging(finals.appliedScores) { current, _ in current }

        return DoubleEliminationBrackets(
            winners: winners.layout, losers: losers.layout, finals: finals.layout,
            appliedResults: appliedResults, appliedScores: appliedScores
        )
    }

    /// Formats a 1-based ordinal as an Elimination-bracket game label — A, B, C...Z,
    /// then AA, BB...ZZ, then AAA... — doubling (tripling, ...) the letter each time the
    /// alphabet wraps, rather than advancing to a second distinct letter the way a
    /// spreadsheet column would (so the 27th game is "AA", not "AB").
    static func letterLabel(_ ordinal: Int) -> String {
        let zeroBased = ordinal - 1
        let repeatCount = zeroBased / 26 + 1
        let letterIndex = zeroBased % 26
        let letter = Character(UnicodeScalar(65 + letterIndex)!)
        return String(repeating: letter, count: repeatCount)
    }

    // MARK: - Losers bracket

    /// The losers (Elimination) bracket's final two match columns — the semifinal and
    /// the final — re-exposed with their real `matchID`/`matchLabel` so
    /// `makeFinalsLayout` can redraw them (fresh frames, same identity) alongside the
    /// Championship bracket's champion. That shared identity is what visually
    /// "connects" the two brackets into a single picture on the Finals page: tapping
    /// either copy of a slot decides the same underlying match. Both arrays are empty
    /// when the field is too small to have an Elimination bracket at all (a
    /// 2-competitor field — see the early return in `makeLosersLayout`).
    struct LosersTail: Equatable {
        let semifinal: [BracketSlotNode]
        let final: [BracketSlotNode]
    }

    /// The losers bracket alternates two column kinds per major round: a "minor"
    /// column where that round's survivors simply play each other, and a "major"
    /// column where a fresh loser dropping in from the winners bracket (top slot)
    /// faces the minor round's survivor (bottom slot). Column 0 is itself a minor
    /// column, seeded directly from the winners bracket's round-0 losers rather than
    /// from a previous losers-bracket column.
    private static func makeLosersLayout(
        field: [BracketCompetitor],
        winnersLosers: [BracketMatchID: BracketCompetitor?],
        results: [BracketMatchID: UUID],
        scores: [BracketMatchID: BracketMatchScore],
        style: BracketStyle,
        winnersGameNumbers: [BracketMatchID: Int]
    ) -> (
        layout: BracketLayout,
        champion: BracketCompetitor?,
        appliedResults: [BracketMatchID: UUID],
        appliedScores: [BracketMatchID: BracketMatchScore],
        semifinalLoser: BracketCompetitor?,
        finalLoser: BracketCompetitor?,
        tail: LosersTail
    ) {
        let fieldCount = field.count
        let teamCount = fieldCount / 2

        func placeholder(forLoserOf wbMatchID: BracketMatchID) -> String {
            "Loser of Game \(winnersGameNumbers[wbMatchID] ?? 0)"
        }

        // A 2-competitor field's winners bracket is a single match — its lone loser is
        // already the losers-bracket "champion," with no losers-bracket match at all.
        guard teamCount >= 2 else {
            let loserMatchID = BracketMatchID(section: .winners, column: 0, index: 0)
            let loser = winnersLosers[loserMatchID] ?? nil
            let frame = CGRect(x: style.canvasMargin, y: style.canvasMargin, width: style.slotWidth, height: style.slotHeight)
            let node = BracketSlotNode(
                id: UUID(), round: 0, indexInRound: 0, competitor: loser, frame: frame,
                placeholder: loser == nil ? placeholder(forLoserOf: loserMatchID) : nil
            )
            let size = CGSize(width: style.canvasMargin * 2 + style.slotWidth, height: style.canvasMargin * 2 + style.slotHeight)
            return (
                BracketLayout(rounds: [[node]], connectors: [], canvasSize: size), loser, [:], [:],
                nil, nil, LosersTail(semifinal: [], final: [])
            )
        }

        let majorRounds = teamCount.trailingZeroBitCount // log2(teamCount)
        let totalColumns = 2 * majorRounds
        let pitch = style.slotHeight + style.verticalSpacing

        var letterOrdinals: [BracketMatchID: Int] = [:]
        var nextLetterOrdinal = 1
        func label(for matchID: BracketMatchID) -> String {
            if let existing = letterOrdinals[matchID] { return letterLabel(existing) }
            let assigned = nextLetterOrdinal
            letterOrdinals[matchID] = assigned
            nextLetterOrdinal += 1
            return letterLabel(assigned)
        }

        var columns: [[BracketSlotNode]] = []
        var connectors: [BracketConnector] = []
        var appliedResults: [BracketMatchID: UUID] = [:]
        var appliedScores: [BracketMatchID: BracketMatchScore] = [:]
        var semifinalLoser: BracketCompetitor?
        var finalLoser: BracketCompetitor?

        // Column 0: the losers of every winners-bracket round-0 match, in match order.
        var firstColumn: [BracketSlotNode] = []
        for j in 0 ..< (fieldCount / 2) {
            let wbMatchID = BracketMatchID(section: .winners, column: 0, index: j)
            let competitor = winnersLosers[wbMatchID] ?? nil
            let top = style.canvasMargin + CGFloat(j) * pitch
            let frame = CGRect(x: style.canvasMargin, y: top, width: style.slotWidth, height: style.slotHeight)
            let matchID = BracketMatchID(section: .losers, column: 0, index: j / 2)
            firstColumn.append(BracketSlotNode(
                id: UUID(), round: 0, indexInRound: j, competitor: competitor, frame: frame,
                matchID: matchID, matchLabel: label(for: matchID),
                placeholder: competitor == nil ? placeholder(forLoserOf: wbMatchID) : nil
            ))
        }
        columns.append(firstColumn)

        var champion: BracketCompetitor?

        for column in 0 ..< totalColumns {
            let current = columns[column]
            let matchCount = current.count / 2
            let x = style.canvasMargin + CGFloat(column + 1) * (style.slotWidth + style.horizontalSpacing)
            let isLastColumn = column == totalColumns - 1

            var destinations: [(frame: CGRect, competitor: BracketCompetitor?)] = []
            for g in 0 ..< matchCount {
                let top = current[g * 2]
                let bottom = current[g * 2 + 1]
                let matchID = BracketMatchID(section: .losers, column: column, index: g)
                let decision = BracketDrawBuilder.decideMatch(top: top.competitor, bottom: bottom.competitor, matchID: matchID, results: results)
                if decision.usedResult, let winnerID = results[matchID] {
                    appliedResults[matchID] = winnerID
                }
                let topOutcome = BracketDrawBuilder.outcome(of: top.competitor, decision: decision)
                let bottomOutcome = BracketDrawBuilder.outcome(of: bottom.competitor, decision: decision)
                columns[column][g * 2].outcome = topOutcome
                columns[column][g * 2 + 1].outcome = bottomOutcome
                if decision.usedResult, let matchScore = scores[matchID] {
                    columns[column][g * 2].competitor?.score = topOutcome == .won ? matchScore.winnerScore : matchScore.loserScore
                    columns[column][g * 2 + 1].competitor?.score = bottomOutcome == .won ? matchScore.winnerScore : matchScore.loserScore
                    appliedScores[matchID] = matchScore
                }

                if column == totalColumns - 2 {
                    semifinalLoser = decision.loser
                }
                if column == totalColumns - 1 {
                    finalLoser = decision.loser
                }

                let destinationY = (top.frame.maxY + bottom.frame.maxY) / 2
                let frame = CGRect(x: x, y: destinationY - style.slotHeight, width: style.slotWidth, height: style.slotHeight)
                destinations.append((frame, decision.winner))

                connectors.append(BracketConnector(
                    topFeederBottom: CGPoint(x: top.frame.maxX, y: top.frame.maxY),
                    bottomFeederBottom: CGPoint(x: bottom.frame.maxX, y: bottom.frame.maxY),
                    destinationBottom: CGPoint(x: frame.minX, y: destinationY),
                    matchLabel: label(for: matchID)
                ))
            }

            if isLastColumn {
                champion = destinations.first?.competitor
                let frame = destinations.first?.frame ?? .zero
                let feederMatchID = BracketMatchID(section: .losers, column: column, index: 0)
                columns.append([BracketSlotNode(
                    id: UUID(), round: column + 1, indexInRound: 0, competitor: champion, frame: frame,
                    placeholder: champion == nil ? "Winner of Game \(label(for: feederMatchID))" : nil
                )])
                break
            }

            let nextIsMajor = column.isMultiple(of: 2) // column+1 is major whenever column is even
            var next: [BracketSlotNode] = []
            if nextIsMajor {
                let wbColumn = column / 2 + 1
                // Only the very first drop-in column is cross-seeded. Dropping a
                // round-2 loser straight down would immediately rematch the team that
                // just beat them — their shared lineage is still concentrated in one
                // losers-bracket match at that point. Every later drop-in round's
                // losers are already thoroughly mixed with the survivors they're about
                // to face, so they drop straight down — including the Championship
                // final's own loser, which always lands here last.
                let crossSeed = wbColumn == 1
                for (g, destination) in destinations.enumerated() {
                    let matchID = BracketMatchID(section: .losers, column: column + 1, index: g)
                    let feederMatchID = BracketMatchID(section: .losers, column: column, index: g)
                    let wbIndex = crossSeed ? (g + destinations.count / 2) % destinations.count : g
                    let wbMatchID = BracketMatchID(section: .winners, column: wbColumn, index: wbIndex)
                    let dropIn = winnersLosers[wbMatchID] ?? nil
                    let bottomFrame = destination.frame
                    let topMaxY = bottomFrame.maxY - pitch
                    let topFrame = CGRect(x: bottomFrame.minX, y: topMaxY - style.slotHeight, width: style.slotWidth, height: style.slotHeight)
                    let gameLabel = label(for: matchID)
                    next.append(BracketSlotNode(
                        id: UUID(), round: column + 1, indexInRound: g * 2, competitor: dropIn, frame: topFrame,
                        matchID: matchID, matchLabel: gameLabel,
                        placeholder: dropIn == nil ? placeholder(forLoserOf: wbMatchID) : nil
                    ))
                    next.append(BracketSlotNode(
                        id: UUID(), round: column + 1, indexInRound: g * 2 + 1, competitor: destination.competitor, frame: bottomFrame,
                        matchID: matchID, matchLabel: gameLabel,
                        placeholder: destination.competitor == nil ? "Winner of Game \(label(for: feederMatchID))" : nil
                    ))
                }
            } else {
                for (g, destination) in destinations.enumerated() {
                    let matchID = BracketMatchID(section: .losers, column: column + 1, index: g / 2)
                    let feederMatchID = BracketMatchID(section: .losers, column: column, index: g)
                    next.append(BracketSlotNode(
                        id: UUID(), round: column + 1, indexInRound: g, competitor: destination.competitor, frame: destination.frame,
                        matchID: matchID, matchLabel: label(for: matchID),
                        placeholder: destination.competitor == nil ? "Winner of Game \(label(for: feederMatchID))" : nil
                    ))
                }
            }
            columns.append(next)
        }

        let tail = LosersTail(semifinal: columns[totalColumns - 2], final: columns[totalColumns - 1])
        let layout = fitted(columns: columns, connectors: connectors, style: style)
        return (layout, champion, appliedResults, appliedScores, semifinalLoser, finalLoser, tail)
    }

    // MARK: - Finals

    /// A clone of `node` repositioned to a fresh frame, keeping its identity
    /// (`matchID`/`matchLabel`) so tapping it decides the same match as the original —
    /// see `LosersTail`.
    private static func reframed(_ node: BracketSlotNode, x: CGFloat, y: CGFloat, style: BracketStyle) -> BracketSlotNode {
        BracketSlotNode(
            id: node.id, round: node.round, indexInRound: node.indexInRound, competitor: node.competitor,
            frame: CGRect(x: x, y: y, width: style.slotWidth, height: style.slotHeight),
            matchID: node.matchID, matchLabel: node.matchLabel, placeholder: node.placeholder, outcome: node.outcome
        )
    }

    /// The 1st–4th place summary box — shared by the double-elimination Finals and
    /// the single-elimination Finals, which only ever reports 1st/2nd.
    private static func makeResultsBox(placements: [BracketPlacement], maxY: CGFloat, style: BracketStyle) -> BracketFinalResults {
        let resultsFrame = CGRect(
            x: style.canvasMargin, y: maxY + style.verticalSpacing * 3,
            width: style.slotWidth + 60, height: CGFloat(placements.count) * style.slotHeight + style.canvasMargin
        )
        return BracketFinalResults(frame: resultsFrame, placements: placements)
    }

    /// The Finals canvas's natural size — wide enough for its last column, tall
    /// enough for both the bracket itself and the results box below it.
    private static func finalsCanvasSize(lastColumn: Int, maxY: CGFloat, resultsFrame: CGRect, style: BracketStyle) -> CGSize {
        let lastColumnX = style.canvasMargin + CGFloat(lastColumn) * (style.slotWidth + style.horizontalSpacing)
        let canvasWidth = lastColumnX + style.slotWidth + style.canvasMargin
        let canvasHeight = max(maxY, resultsFrame.maxY) + style.canvasMargin
        return CGSize(width: max(canvasWidth, resultsFrame.maxX + style.canvasMargin), height: canvasHeight)
    }

    /// The grand final pits the two bracket champions against each other; if the
    /// Championship bracket's champion loses it (their first loss), a bracket-reset
    /// decider is required, since the format only eliminates them on a second loss.
    /// Unlike the old always-drawn "if necessary" placeholder, the reset is now simply
    /// absent from `rounds`/`connectors` until the grand final is decided *and* the
    /// Championship side is the one who lost it.
    private static func makeDecidingTail(
        topCompetitor: BracketCompetitor?,
        bottomCompetitor: BracketCompetitor?,
        topPlaceholder: String,
        bottomPlaceholder: String,
        topY: CGFloat,
        bottomY: CGFloat,
        startColumn: Int,
        grandFinalNumber: Int,
        resetNumber: Int,
        results: [BracketMatchID: UUID],
        scores: [BracketMatchID: BracketMatchScore],
        style: BracketStyle
    ) -> (
        rounds: [[BracketSlotNode]],
        connectors: [BracketConnector],
        appliedResults: [BracketMatchID: UUID],
        appliedScores: [BracketMatchID: BracketMatchScore],
        grandFinal: (winner: BracketCompetitor?, loser: BracketCompetitor?, usedResult: Bool),
        reset: (winner: BracketCompetitor?, loser: BracketCompetitor?, usedResult: Bool)?,
        maxY: CGFloat,
        lastColumn: Int
    ) {
        let grandFinalID = BracketMatchID(section: .finals, column: 0, index: 0)
        let resetID = BracketMatchID(section: .finals, column: 1, index: 0)
        var appliedResults: [BracketMatchID: UUID] = [:]
        var appliedScores: [BracketMatchID: BracketMatchScore] = [:]

        func columnX(_ column: Int) -> CGFloat { style.canvasMargin + CGFloat(column) * (style.slotWidth + style.horizontalSpacing) }

        let grandFinal = BracketDrawBuilder.decideMatch(top: topCompetitor, bottom: bottomCompetitor, matchID: grandFinalID, results: results)
        if grandFinal.usedResult, let winnerID = results[grandFinalID] {
            appliedResults[grandFinalID] = winnerID
        }
        var gfTopCompetitor = topCompetitor
        var gfBottomCompetitor = bottomCompetitor
        let gfTopOutcome = BracketDrawBuilder.outcome(of: topCompetitor, decision: grandFinal)
        let gfBottomOutcome = BracketDrawBuilder.outcome(of: bottomCompetitor, decision: grandFinal)
        if grandFinal.usedResult, let matchScore = scores[grandFinalID] {
            gfTopCompetitor?.score = gfTopOutcome == .won ? matchScore.winnerScore : matchScore.loserScore
            gfBottomCompetitor?.score = gfBottomOutcome == .won ? matchScore.winnerScore : matchScore.loserScore
            appliedScores[grandFinalID] = matchScore
        }

        let gfTopFrame = CGRect(x: columnX(startColumn), y: topY, width: style.slotWidth, height: style.slotHeight)
        let gfBottomFrame = CGRect(x: columnX(startColumn), y: bottomY, width: style.slotWidth, height: style.slotHeight)
        let gfTop = BracketSlotNode(
            id: UUID(), round: 1, indexInRound: 0, competitor: gfTopCompetitor, frame: gfTopFrame,
            matchID: grandFinalID, matchLabel: "\(grandFinalNumber)",
            placeholder: topCompetitor == nil ? topPlaceholder : nil,
            outcome: gfTopOutcome
        )
        let gfBottom = BracketSlotNode(
            id: UUID(), round: 1, indexInRound: 1, competitor: gfBottomCompetitor, frame: gfBottomFrame,
            matchID: grandFinalID, matchLabel: "\(grandFinalNumber)",
            placeholder: bottomCompetitor == nil ? bottomPlaceholder : nil,
            outcome: gfBottomOutcome
        )

        // The Championship champion starts the grand final undefeated — a reset is
        // only required if they're the one who loses it.
        let resetNeeded = grandFinal.loser != nil && grandFinal.loser?.id == topCompetitor?.id
        let nextColumn = startColumn + 1
        let gfDestinationY = (gfTopFrame.maxY + gfBottomFrame.maxY) / 2

        var rounds: [[BracketSlotNode]] = [[gfTop, gfBottom]]
        var connectors: [BracketConnector] = [
            BracketConnector(
                topFeederBottom: CGPoint(x: gfTopFrame.maxX, y: gfTopFrame.maxY),
                bottomFeederBottom: CGPoint(x: gfBottomFrame.maxX, y: gfBottomFrame.maxY),
                destinationBottom: CGPoint(x: columnX(nextColumn), y: gfDestinationY),
                matchLabel: "\(grandFinalNumber)"
            ),
        ]

        guard resetNeeded else {
            let championFrame = CGRect(
                x: columnX(nextColumn), y: gfDestinationY - style.slotHeight, width: style.slotWidth, height: style.slotHeight
            )
            let championNode = BracketSlotNode(
                id: UUID(), round: 2, indexInRound: 0, competitor: grandFinal.winner, frame: championFrame,
                placeholder: grandFinal.winner == nil ? "Winner of Game \(grandFinalNumber)" : nil
            )
            rounds.append([championNode])
            return (rounds, connectors, appliedResults, appliedScores, grandFinal, nil, gfBottomFrame.maxY, nextColumn)
        }

        let reset = BracketDrawBuilder.decideMatch(top: topCompetitor, bottom: bottomCompetitor, matchID: resetID, results: results)
        if reset.usedResult, let winnerID = results[resetID] {
            appliedResults[resetID] = winnerID
        }
        var resetTopCompetitor = topCompetitor
        var resetBottomCompetitor = bottomCompetitor
        let resetTopOutcome = BracketDrawBuilder.outcome(of: topCompetitor, decision: reset)
        let resetBottomOutcome = BracketDrawBuilder.outcome(of: bottomCompetitor, decision: reset)
        if reset.usedResult, let matchScore = scores[resetID] {
            resetTopCompetitor?.score = resetTopOutcome == .won ? matchScore.winnerScore : matchScore.loserScore
            resetBottomCompetitor?.score = resetBottomOutcome == .won ? matchScore.winnerScore : matchScore.loserScore
            appliedScores[resetID] = matchScore
        }

        let resetTopFrame = CGRect(x: columnX(nextColumn), y: topY, width: style.slotWidth, height: style.slotHeight)
        let resetBottomFrame = CGRect(x: columnX(nextColumn), y: bottomY, width: style.slotWidth, height: style.slotHeight)
        let resetTop = BracketSlotNode(
            id: UUID(), round: 2, indexInRound: 0, competitor: resetTopCompetitor, frame: resetTopFrame,
            matchID: resetID, matchLabel: "\(resetNumber)",
            placeholder: topCompetitor == nil ? topPlaceholder : nil,
            outcome: resetTopOutcome
        )
        let resetBottom = BracketSlotNode(
            id: UUID(), round: 2, indexInRound: 1, competitor: resetBottomCompetitor, frame: resetBottomFrame,
            matchID: resetID, matchLabel: "\(resetNumber)",
            placeholder: bottomCompetitor == nil ? bottomPlaceholder : nil,
            outcome: resetBottomOutcome
        )
        rounds.append([resetTop, resetBottom])

        let resetDestinationY = (resetTopFrame.maxY + resetBottomFrame.maxY) / 2
        let championColumn = nextColumn + 1
        let championFrame = CGRect(
            x: columnX(championColumn), y: resetDestinationY - style.slotHeight, width: style.slotWidth, height: style.slotHeight
        )
        let championNode = BracketSlotNode(
            id: UUID(), round: 3, indexInRound: 0, competitor: reset.winner, frame: championFrame,
            placeholder: reset.winner == nil ? "Winner of Game \(resetNumber)" : nil
        )
        rounds.append([championNode])

        connectors.append(BracketConnector(
            topFeederBottom: CGPoint(x: resetTopFrame.maxX, y: resetTopFrame.maxY),
            bottomFeederBottom: CGPoint(x: resetBottomFrame.maxX, y: resetBottomFrame.maxY),
            destinationBottom: CGPoint(x: championFrame.minX, y: resetDestinationY),
            matchLabel: "\(resetNumber)"
        ))

        return (rounds, connectors, appliedResults, appliedScores, grandFinal, reset, resetBottomFrame.maxY, championColumn)
    }

    /// `losersTail` is empty for a 2-competitor field, which has no Elimination
    /// bracket at all — the Championship final (its only game) feeds the grand final
    /// directly. Otherwise, the Finals bracket starts at the Elimination semifinal;
    /// the Championship final is redrawn one column over, indented to align with —
    /// and stacked directly above — the Elimination final it's paired against; and
    /// the two finals converge at the grand final. One connected bracket, per the T16
    /// reference.
    private static func makeFinalsLayout(
        winnersChampion: BracketCompetitor?,
        losersChampion: BracketCompetitor?,
        results: [BracketMatchID: UUID],
        scores: [BracketMatchID: BracketMatchScore],
        style: BracketStyle,
        startingGameNumber: Int,
        championshipFinalSlots: [BracketSlotNode],
        losersTail: LosersTail,
        losersSemifinalLoser: BracketCompetitor?,
        losersFinalLoser: BracketCompetitor?,
        thirdPlaceRanking: ThirdPlaceRanking
    ) -> (layout: BracketLayout, appliedResults: [BracketMatchID: UUID], appliedScores: [BracketMatchID: BracketMatchScore]) {
        let grandFinalNumber = startingGameNumber
        let resetNumber = startingGameNumber + 1
        let pitch = style.slotHeight + style.verticalSpacing
        func columnX(_ column: Int) -> CGFloat { style.canvasMargin + CGFloat(column) * (style.slotWidth + style.horizontalSpacing) }

        func assemble(
            rounds: [[BracketSlotNode]],
            connectors: [BracketConnector],
            appliedResults: [BracketMatchID: UUID],
            appliedScores: [BracketMatchID: BracketMatchScore],
            grandFinal: (winner: BracketCompetitor?, loser: BracketCompetitor?, usedResult: Bool),
            reset: (winner: BracketCompetitor?, loser: BracketCompetitor?, usedResult: Bool)?,
            maxY: CGFloat,
            lastColumn: Int
        ) -> (layout: BracketLayout, appliedResults: [BracketMatchID: UUID], appliedScores: [BracketMatchID: BracketMatchScore]) {
            let usingReset = reset != nil
            let decidingNumber = usingReset ? resetNumber : grandFinalNumber
            let winner = usingReset ? reset?.winner : grandFinal.winner
            let loser = usingReset ? reset?.loser : grandFinal.loser

            var placements = [
                BracketPlacement(place: 1, competitor: winner, sourceLabel: "W-\(decidingNumber)"),
                BracketPlacement(place: 2, competitor: loser, sourceLabel: "L-\(decidingNumber)"),
            ]
            if thirdPlaceRanking != .none, let finalLabel = losersTail.final.first?.matchLabel {
                placements.append(BracketPlacement(place: 3, competitor: losersFinalLoser, sourceLabel: "L-\(finalLabel)"))
            }
            if thirdPlaceRanking == .thirdAndFourth, let semifinalLabel = losersTail.semifinal.first?.matchLabel {
                placements.append(BracketPlacement(place: 4, competitor: losersSemifinalLoser, sourceLabel: "L-\(semifinalLabel)"))
            }

            let finalResults = makeResultsBox(placements: placements, maxY: maxY, style: style)
            let canvasSize = finalsCanvasSize(lastColumn: lastColumn, maxY: maxY, resultsFrame: finalResults.frame, style: style)
            let layout = BracketLayout(rounds: rounds, connectors: connectors, canvasSize: canvasSize, finalResults: finalResults)
            return (layout, appliedResults, appliedScores)
        }

        guard losersTail.semifinal.isEmpty == false else {
            // 2-competitor field: no Elimination bracket at all — the Championship
            // final (its only game) feeds the grand final directly; there's no
            // Elimination match to redraw, so that side is a plain passthrough.
            let champTop = reframed(championshipFinalSlots[0], x: columnX(0), y: style.canvasMargin, style: style)
            let champBottom = reframed(championshipFinalSlots[1], x: columnX(0), y: style.canvasMargin + pitch, style: style)
            let champDestinationY = (champTop.frame.maxY + champBottom.frame.maxY) / 2
            let grandFinalTopY = champDestinationY - style.slotHeight

            let tail = makeDecidingTail(
                topCompetitor: winnersChampion, bottomCompetitor: losersChampion,
                topPlaceholder: "Championship Champion", bottomPlaceholder: "Elimination Champion",
                topY: grandFinalTopY, bottomY: grandFinalTopY + pitch,
                startColumn: 1, grandFinalNumber: grandFinalNumber, resetNumber: resetNumber,
                results: results, scores: scores, style: style
            )
            let connector = BracketConnector(
                topFeederBottom: CGPoint(x: champTop.frame.maxX, y: champTop.frame.maxY),
                bottomFeederBottom: CGPoint(x: champBottom.frame.maxX, y: champBottom.frame.maxY),
                destinationBottom: CGPoint(x: columnX(1), y: champDestinationY),
                matchLabel: champTop.matchLabel
            )
            return assemble(
                rounds: [[champTop, champBottom]] + tail.rounds, connectors: [connector] + tail.connectors,
                appliedResults: tail.appliedResults, appliedScores: tail.appliedScores, grandFinal: tail.grandFinal, reset: tail.reset,
                maxY: max(champBottom.frame.maxY, tail.maxY), lastColumn: tail.lastColumn
            )
        }

        // Column 0: the Elimination semifinal only.
        let semifinalSource = losersTail.semifinal
        let semiTop = reframed(semifinalSource[0], x: columnX(0), y: style.canvasMargin + pitch, style: style)
        let semiBottom = reframed(semifinalSource[1], x: columnX(0), y: style.canvasMargin + 2 * pitch, style: style)
        let semiDestinationY = (semiTop.frame.maxY + semiBottom.frame.maxY) / 2

        // Column 1: the Elimination final (fed by the semifinal's winner and the
        // Championship final's own loser), with the Championship final redrawn
        // directly above it — indented one column over so the two finals align.
        let finalSource = losersTail.final
        let finalBottom = reframed(finalSource[1], x: columnX(1), y: semiDestinationY - style.slotHeight, style: style)
        let finalTop = reframed(finalSource[0], x: columnX(1), y: finalBottom.frame.minY - pitch, style: style)
        let champBottom = reframed(championshipFinalSlots[1], x: columnX(1), y: finalTop.frame.minY - pitch, style: style)
        let champTop = reframed(championshipFinalSlots[0], x: columnX(1), y: champBottom.frame.minY - pitch, style: style)

        var connectors: [BracketConnector] = [
            BracketConnector(
                topFeederBottom: CGPoint(x: semiTop.frame.maxX, y: semiTop.frame.maxY),
                bottomFeederBottom: CGPoint(x: semiBottom.frame.maxX, y: semiBottom.frame.maxY),
                destinationBottom: CGPoint(x: finalBottom.frame.minX, y: semiDestinationY),
                matchLabel: semifinalSource[0].matchLabel
            ),
        ]

        let champDestinationY = (champTop.frame.maxY + champBottom.frame.maxY) / 2
        let finalDestinationY = (finalTop.frame.maxY + finalBottom.frame.maxY) / 2

        connectors.append(BracketConnector(
            topFeederBottom: CGPoint(x: champTop.frame.maxX, y: champTop.frame.maxY),
            bottomFeederBottom: CGPoint(x: champBottom.frame.maxX, y: champBottom.frame.maxY),
            destinationBottom: CGPoint(x: columnX(2), y: champDestinationY),
            matchLabel: champTop.matchLabel
        ))
        connectors.append(BracketConnector(
            topFeederBottom: CGPoint(x: finalTop.frame.maxX, y: finalTop.frame.maxY),
            bottomFeederBottom: CGPoint(x: finalBottom.frame.maxX, y: finalBottom.frame.maxY),
            destinationBottom: CGPoint(x: columnX(2), y: finalDestinationY),
            matchLabel: finalSource[0].matchLabel
        ))

        let tail = makeDecidingTail(
            topCompetitor: winnersChampion, bottomCompetitor: losersChampion,
            topPlaceholder: "Championship Champion", bottomPlaceholder: "Elimination Champion",
            topY: champDestinationY - style.slotHeight, bottomY: finalDestinationY - style.slotHeight,
            startColumn: 2, grandFinalNumber: grandFinalNumber, resetNumber: resetNumber,
            results: results, scores: scores, style: style
        )

        let rounds: [[BracketSlotNode]] = [[semiTop, semiBottom], [champTop, champBottom, finalTop, finalBottom]] + tail.rounds
        connectors.append(contentsOf: tail.connectors)
        let maxY = max(semiBottom.frame.maxY, finalBottom.frame.maxY, tail.maxY)

        return assemble(
            rounds: rounds, connectors: connectors, appliedResults: tail.appliedResults, appliedScores: tail.appliedScores,
            grandFinal: tail.grandFinal, reset: tail.reset, maxY: maxY, lastColumn: tail.lastColumn
        )
    }

    /// Single elimination has no Elimination bracket at all — the Finals page just
    /// redraws the Championship bracket's own last two rounds (semifinals, then the
    /// final) so the tournament's ending still reads as its own small bracket. Every
    /// match shown here was already decided (or not) by `winnersLayout`, so this is a
    /// pure geometry re-render: no new `BracketMatchID`s, no reset, no grand final —
    /// just the final's own winner as the tournament champion.
    private static func makeSingleEliminationFinalsLayout(winnersLayout: BracketLayout, style: BracketStyle) -> BracketLayout {
        let pitch = style.slotHeight + style.verticalSpacing
        func columnX(_ column: Int) -> CGFloat { style.canvasMargin + CGFloat(column) * (style.slotWidth + style.horizontalSpacing) }

        let roundCount = winnersLayout.rounds.count
        let finalSlots = winnersLayout.rounds[roundCount - 2] // always exactly 2 nodes: the final's own entrants

        var rounds: [[BracketSlotNode]] = []
        var connectors: [BracketConnector] = []
        let finalTop: BracketSlotNode
        let finalBottom: BracketSlotNode

        // Every bracket big enough to have a final has exactly two semifinal matches
        // feeding it (four slots), regardless of the overall field size — a 2-
        // competitor field is the only exception, where the final is the only match.
        if roundCount >= 3 {
            let semifinalSource = winnersLayout.rounds[roundCount - 3]
            let semiTop0 = reframed(semifinalSource[0], x: columnX(0), y: style.canvasMargin, style: style)
            let semiBottom0 = reframed(semifinalSource[1], x: columnX(0), y: style.canvasMargin + pitch, style: style)
            let semiTop1 = reframed(semifinalSource[2], x: columnX(0), y: style.canvasMargin + 2 * pitch, style: style)
            let semiBottom1 = reframed(semifinalSource[3], x: columnX(0), y: style.canvasMargin + 3 * pitch, style: style)
            rounds.append([semiTop0, semiBottom0, semiTop1, semiBottom1])

            let destination0Y = (semiTop0.frame.maxY + semiBottom0.frame.maxY) / 2
            let destination1Y = (semiTop1.frame.maxY + semiBottom1.frame.maxY) / 2
            finalTop = reframed(finalSlots[0], x: columnX(1), y: destination0Y - style.slotHeight, style: style)
            finalBottom = reframed(finalSlots[1], x: columnX(1), y: destination1Y - style.slotHeight, style: style)

            connectors.append(BracketConnector(
                topFeederBottom: CGPoint(x: semiTop0.frame.maxX, y: semiTop0.frame.maxY),
                bottomFeederBottom: CGPoint(x: semiBottom0.frame.maxX, y: semiBottom0.frame.maxY),
                destinationBottom: CGPoint(x: finalTop.frame.minX, y: destination0Y),
                matchLabel: semiTop0.matchLabel
            ))
            connectors.append(BracketConnector(
                topFeederBottom: CGPoint(x: semiTop1.frame.maxX, y: semiTop1.frame.maxY),
                bottomFeederBottom: CGPoint(x: semiBottom1.frame.maxX, y: semiBottom1.frame.maxY),
                destinationBottom: CGPoint(x: finalBottom.frame.minX, y: destination1Y),
                matchLabel: semiTop1.matchLabel
            ))
        } else {
            finalTop = reframed(finalSlots[0], x: columnX(0), y: style.canvasMargin, style: style)
            finalBottom = reframed(finalSlots[1], x: columnX(0), y: style.canvasMargin + pitch, style: style)
        }
        rounds.append([finalTop, finalBottom])

        let finalDestinationY = (finalTop.frame.maxY + finalBottom.frame.maxY) / 2
        let championColumn = rounds.count
        let championFrame = CGRect(
            x: columnX(championColumn), y: finalDestinationY - style.slotHeight, width: style.slotWidth, height: style.slotHeight
        )
        let winner = finalTop.outcome == .won ? finalTop.competitor : (finalBottom.outcome == .won ? finalBottom.competitor : nil)
        let loser = finalTop.outcome == .lost ? finalTop.competitor : (finalBottom.outcome == .lost ? finalBottom.competitor : nil)
        let championNode = BracketSlotNode(
            id: UUID(), round: 20, indexInRound: 0, competitor: winner, frame: championFrame,
            placeholder: winner == nil ? "Winner of Game \(finalTop.matchLabel ?? "")" : nil
        )
        rounds.append([championNode])

        connectors.append(BracketConnector(
            topFeederBottom: CGPoint(x: finalTop.frame.maxX, y: finalTop.frame.maxY),
            bottomFeederBottom: CGPoint(x: finalBottom.frame.maxX, y: finalBottom.frame.maxY),
            destinationBottom: CGPoint(x: championFrame.minX, y: finalDestinationY),
            matchLabel: finalTop.matchLabel
        ))

        let decidingLabel = finalTop.matchLabel ?? ""
        let placements = [
            BracketPlacement(place: 1, competitor: winner, sourceLabel: "W-\(decidingLabel)"),
            BracketPlacement(place: 2, competitor: loser, sourceLabel: "L-\(decidingLabel)"),
        ]
        let maxY = max(finalBottom.frame.maxY, championFrame.maxY)
        let finalResults = makeResultsBox(placements: placements, maxY: maxY, style: style)
        let canvasSize = finalsCanvasSize(lastColumn: championColumn, maxY: maxY, resultsFrame: finalResults.frame, style: style)

        return BracketLayout(rounds: rounds, connectors: connectors, canvasSize: canvasSize, finalResults: finalResults)
    }

    // MARK: - Shared geometry

    /// The losers bracket's major-column drop-ins sit one pitch above their match
    /// partner, which can push the topmost slot above `style.canvasMargin` — this
    /// translates every frame down (and widens the canvas) so the whole drawing is
    /// flush with the margin again, the same way every other bracket in the app is.
    private static func fitted(columns: [[BracketSlotNode]], connectors: [BracketConnector], style: BracketStyle) -> BracketLayout {
        let frames = columns.flatMap { $0 }.map(\.frame)
        guard let minY = frames.map(\.minY).min(), let maxY = frames.map(\.maxY).max() else {
            return .empty
        }
        let dy = style.canvasMargin - minY

        let shiftedColumns = columns.map { column in
            column.map { node -> BracketSlotNode in
                var node = node
                node.frame = node.frame.offsetBy(dx: 0, dy: dy)
                return node
            }
        }
        let shiftedConnectors = connectors.map { connector in
            BracketConnector(
                topFeederBottom: CGPoint(x: connector.topFeederBottom.x, y: connector.topFeederBottom.y + dy),
                bottomFeederBottom: CGPoint(x: connector.bottomFeederBottom.x, y: connector.bottomFeederBottom.y + dy),
                destinationBottom: CGPoint(x: connector.destinationBottom.x, y: connector.destinationBottom.y + dy),
                matchLabel: connector.matchLabel
            )
        }

        let columnCount = columns.count
        let width = style.canvasMargin * 2 + CGFloat(columnCount) * style.slotWidth + CGFloat(columnCount - 1) * style.horizontalSpacing
        let height = (maxY - minY) + style.canvasMargin * 2

        return BracketLayout(rounds: shiftedColumns, connectors: shiftedConnectors, canvasSize: CGSize(width: width, height: height))
    }
}
