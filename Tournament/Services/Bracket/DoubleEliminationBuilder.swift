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

    static let empty = DoubleEliminationBrackets(winners: .empty, losers: .empty, finals: .empty, appliedResults: [:])
}

/// Builds a full double-elimination draw — winners bracket, losers bracket, and the
/// grand-final/bracket-reset finals — from a single-elimination `field` (see
/// `BracketDrawBuilder.makeField`) plus the decided results so far. Pure and stateless,
/// like `BracketDrawBuilder`; every match is re-derived from `field` and `results` on
/// every call rather than incrementally updated.
enum DoubleEliminationBuilder {

    static func makeBrackets(field: [BracketCompetitor], results: [BracketMatchID: UUID], style: BracketStyle) -> DoubleEliminationBrackets {
        guard field.count >= 2, (field.count & (field.count - 1)) == 0 else {
            return .empty
        }

        let winners = BracketDrawBuilder.makeWinnersLayout(field: field, results: results, section: .winners, style: style)
        let losers = makeLosersLayout(field: field, winnersLosers: winners.losers, results: results, style: style)
        let winnersChampion = winners.layout.rounds.last?.first?.competitor
        let finals = makeFinalsLayout(winnersChampion: winnersChampion, losersChampion: losers.champion, results: results, style: style)

        let appliedResults = winners.appliedResults
            .merging(losers.appliedResults) { current, _ in current }
            .merging(finals.appliedResults) { current, _ in current }

        return DoubleEliminationBrackets(winners: winners.layout, losers: losers.layout, finals: finals.layout, appliedResults: appliedResults)
    }

    // MARK: - Losers bracket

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
        style: BracketStyle
    ) -> (layout: BracketLayout, champion: BracketCompetitor?, appliedResults: [BracketMatchID: UUID]) {
        let fieldCount = field.count
        let teamCount = fieldCount / 2

        // A 2-competitor field's winners bracket is a single match — its lone loser is
        // already the losers-bracket "champion," with no losers-bracket match at all.
        guard teamCount >= 2 else {
            let loserMatchID = BracketMatchID(section: .winners, column: 0, index: 0)
            let loser = winnersLosers[loserMatchID] ?? nil
            let frame = CGRect(x: style.canvasMargin, y: style.canvasMargin, width: style.slotWidth, height: style.slotHeight)
            let node = BracketSlotNode(
                id: UUID(), round: 0, indexInRound: 0, competitor: loser, frame: frame,
                placeholder: loser == nil ? "Loser of W1-1" : nil
            )
            let size = CGSize(width: style.canvasMargin * 2 + style.slotWidth, height: style.canvasMargin * 2 + style.slotHeight)
            return (BracketLayout(rounds: [[node]], connectors: [], canvasSize: size), loser, [:])
        }

        let majorRounds = teamCount.trailingZeroBitCount // log2(teamCount)
        let totalColumns = 2 * majorRounds
        let pitch = style.slotHeight + style.verticalSpacing

        var columns: [[BracketSlotNode]] = []
        var connectors: [BracketConnector] = []
        var appliedResults: [BracketMatchID: UUID] = [:]

        // Column 0: the losers of every winners-bracket round-0 match, in match order.
        var firstColumn: [BracketSlotNode] = []
        for j in 0 ..< (fieldCount / 2) {
            let wbMatchID = BracketMatchID(section: .winners, column: 0, index: j)
            let competitor = winnersLosers[wbMatchID] ?? nil
            let top = style.canvasMargin + CGFloat(j) * pitch
            let frame = CGRect(x: style.canvasMargin, y: top, width: style.slotWidth, height: style.slotHeight)
            let matchID = BracketMatchID(section: .losers, column: 0, index: j / 2)
            firstColumn.append(BracketSlotNode(
                id: UUID(), round: 0, indexInRound: j, competitor: competitor, frame: frame, matchID: matchID,
                placeholder: competitor == nil ? "Loser of W1-\(j + 1)" : nil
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
                columns[column][g * 2].outcome = BracketDrawBuilder.outcome(of: top.competitor, decision: decision)
                columns[column][g * 2 + 1].outcome = BracketDrawBuilder.outcome(of: bottom.competitor, decision: decision)

                let destinationY = (top.frame.maxY + bottom.frame.maxY) / 2
                let frame = CGRect(x: x, y: destinationY - style.slotHeight, width: style.slotWidth, height: style.slotHeight)
                destinations.append((frame, decision.winner))

                connectors.append(BracketConnector(
                    topFeederBottom: CGPoint(x: top.frame.maxX, y: top.frame.maxY),
                    bottomFeederBottom: CGPoint(x: bottom.frame.maxX, y: bottom.frame.maxY),
                    destinationBottom: CGPoint(x: frame.minX, y: destinationY)
                ))
            }

            if isLastColumn {
                champion = destinations.first?.competitor
                let frame = destinations.first?.frame ?? .zero
                columns.append([BracketSlotNode(id: UUID(), round: column + 1, indexInRound: 0, competitor: champion, frame: frame)])
                break
            }

            let nextIsMajor = column.isMultiple(of: 2) // column+1 is major whenever column is even
            var next: [BracketSlotNode] = []
            if nextIsMajor {
                let wbColumn = column / 2 + 1
                for (g, destination) in destinations.enumerated() {
                    let matchID = BracketMatchID(section: .losers, column: column + 1, index: g)
                    let wbMatchID = BracketMatchID(section: .winners, column: wbColumn, index: g)
                    let dropIn = winnersLosers[wbMatchID] ?? nil
                    let bottomFrame = destination.frame
                    let topMaxY = bottomFrame.maxY - pitch
                    let topFrame = CGRect(x: bottomFrame.minX, y: topMaxY - style.slotHeight, width: style.slotWidth, height: style.slotHeight)
                    next.append(BracketSlotNode(
                        id: UUID(), round: column + 1, indexInRound: g * 2, competitor: dropIn, frame: topFrame, matchID: matchID,
                        placeholder: dropIn == nil ? "Loser of W\(wbColumn + 1)-\(g + 1)" : nil
                    ))
                    next.append(BracketSlotNode(
                        id: UUID(), round: column + 1, indexInRound: g * 2 + 1, competitor: destination.competitor, frame: bottomFrame, matchID: matchID
                    ))
                }
            } else {
                for (g, destination) in destinations.enumerated() {
                    let matchID = BracketMatchID(section: .losers, column: column + 1, index: g / 2)
                    next.append(BracketSlotNode(
                        id: UUID(), round: column + 1, indexInRound: g, competitor: destination.competitor, frame: destination.frame, matchID: matchID
                    ))
                }
            }
            columns.append(next)
        }

        let layout = fitted(columns: columns, connectors: connectors, style: style)
        return (layout, champion, appliedResults)
    }

    // MARK: - Finals

    /// The grand final pits the two bracket champions against each other; if the
    /// winners-bracket champion loses it (their first loss), a bracket-reset decider is
    /// required, since the format only eliminates them on a second loss. Until that's
    /// known, the reset game is drawn provisional ("if necessary").
    private static func makeFinalsLayout(
        winnersChampion: BracketCompetitor?,
        losersChampion: BracketCompetitor?,
        results: [BracketMatchID: UUID],
        style: BracketStyle
    ) -> (layout: BracketLayout, appliedResults: [BracketMatchID: UUID]) {
        let grandFinalID = BracketMatchID(section: .finals, column: 0, index: 0)
        let resetID = BracketMatchID(section: .finals, column: 1, index: 0)
        var appliedResults: [BracketMatchID: UUID] = [:]

        let pitch = style.slotHeight + style.verticalSpacing
        func columnX(_ column: Int) -> CGFloat { style.canvasMargin + CGFloat(column) * (style.slotWidth + style.horizontalSpacing) }

        let grandFinal = BracketDrawBuilder.decideMatch(top: winnersChampion, bottom: losersChampion, matchID: grandFinalID, results: results)
        if grandFinal.usedResult, let winnerID = results[grandFinalID] {
            appliedResults[grandFinalID] = winnerID
        }

        let gfTopFrame = CGRect(x: columnX(0), y: style.canvasMargin, width: style.slotWidth, height: style.slotHeight)
        let gfBottomFrame = CGRect(x: columnX(0), y: style.canvasMargin + pitch, width: style.slotWidth, height: style.slotHeight)
        let gfTop = BracketSlotNode(
            id: UUID(), round: 0, indexInRound: 0, competitor: winnersChampion, frame: gfTopFrame, matchID: grandFinalID,
            placeholder: winnersChampion == nil ? "Winners Bracket Champion" : nil,
            outcome: BracketDrawBuilder.outcome(of: winnersChampion, decision: grandFinal)
        )
        let gfBottom = BracketSlotNode(
            id: UUID(), round: 0, indexInRound: 1, competitor: losersChampion, frame: gfBottomFrame, matchID: grandFinalID,
            placeholder: losersChampion == nil ? "Losers Bracket Champion" : nil,
            outcome: BracketDrawBuilder.outcome(of: losersChampion, decision: grandFinal)
        )

        // The winners-bracket champion starts the grand final undefeated — a reset is
        // only required if they're the one who loses it.
        let resetNeeded = grandFinal.loser != nil && grandFinal.loser?.id == winnersChampion?.id

        let resetTopFrame = CGRect(x: columnX(1), y: style.canvasMargin, width: style.slotWidth, height: style.slotHeight)
        let resetBottomFrame = CGRect(x: columnX(1), y: style.canvasMargin + pitch, width: style.slotWidth, height: style.slotHeight)
        let reset = resetNeeded
            ? BracketDrawBuilder.decideMatch(top: winnersChampion, bottom: losersChampion, matchID: resetID, results: results)
            : (winner: Optional<BracketCompetitor>.none, loser: Optional<BracketCompetitor>.none, usedResult: false)
        if reset.usedResult, let winnerID = results[resetID] {
            appliedResults[resetID] = winnerID
        }
        let resetTop = BracketSlotNode(
            id: UUID(), round: 1, indexInRound: 0, competitor: winnersChampion, frame: resetTopFrame, matchID: resetID,
            placeholder: winnersChampion == nil ? "Winners Bracket Champion" : nil,
            outcome: BracketDrawBuilder.outcome(of: winnersChampion, decision: reset),
            isProvisional: resetNeeded == false
        )
        let resetBottom = BracketSlotNode(
            id: UUID(), round: 1, indexInRound: 1, competitor: losersChampion, frame: resetBottomFrame, matchID: resetID,
            placeholder: losersChampion == nil ? "Losers Bracket Champion" : nil,
            outcome: BracketDrawBuilder.outcome(of: losersChampion, decision: reset),
            isProvisional: resetNeeded == false
        )

        let champion = resetNeeded ? reset.winner : grandFinal.winner
        let destinationY = (resetTopFrame.maxY + resetBottomFrame.maxY) / 2
        let championFrame = CGRect(x: columnX(2), y: destinationY - style.slotHeight, width: style.slotWidth, height: style.slotHeight)
        let championNode = BracketSlotNode(id: UUID(), round: 2, indexInRound: 0, competitor: champion, frame: championFrame)

        let connector = BracketConnector(
            topFeederBottom: CGPoint(x: resetTopFrame.maxX, y: resetTopFrame.maxY),
            bottomFeederBottom: CGPoint(x: resetBottomFrame.maxX, y: resetBottomFrame.maxY),
            destinationBottom: CGPoint(x: championFrame.minX, y: destinationY),
            isProvisional: resetNeeded == false
        )

        let canvasSize = CGSize(
            width: style.canvasMargin * 2 + 3 * style.slotWidth + 2 * style.horizontalSpacing,
            height: style.canvasMargin * 2 + 2 * style.slotHeight + style.verticalSpacing
        )
        let layout = BracketLayout(rounds: [[gfTop, gfBottom], [resetTop, resetBottom], [championNode]], connectors: [connector], canvasSize: canvasSize)
        return (layout, appliedResults)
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
                isProvisional: connector.isProvisional
            )
        }

        let columnCount = columns.count
        let width = style.canvasMargin * 2 + CGFloat(columnCount) * style.slotWidth + CGFloat(columnCount - 1) * style.horizontalSpacing
        let height = (maxY - minY) + style.canvasMargin * 2

        return BracketLayout(rounds: shiftedColumns, connectors: shiftedConnectors, canvasSize: CGSize(width: width, height: height))
    }
}
