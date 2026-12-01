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

    /// Lays every round out left to right. Round 0 holds the actual field, evenly
    /// spaced; each later round's slot sits at the vertical midpoint of its two
    /// feeders' bottom borders, which is what gives the drawing its standard stair-step
    /// connector shape.
    static func makeLayout(field: [BracketCompetitor], style: BracketStyle) -> BracketLayout {
        guard field.count >= 2, (field.count & (field.count - 1)) == 0 else {
            return .empty
        }

        let roundCount = field.count.trailingZeroBitCount + 1 // +1 for the champion round

        var firstRoundNodes: [BracketSlotNode] = []
        var previousBottoms: [CGFloat] = []
        for (index, competitor) in field.enumerated() {
            let top = style.canvasMargin + CGFloat(index) * (style.slotHeight + style.verticalSpacing)
            let frame = CGRect(x: style.canvasMargin, y: top, width: style.slotWidth, height: style.slotHeight)
            firstRoundNodes.append(BracketSlotNode(id: UUID(), round: 0, indexInRound: index, competitor: competitor, frame: frame))
            previousBottoms.append(frame.maxY)
        }

        var rounds: [[BracketSlotNode]] = [firstRoundNodes]
        var connectors: [BracketConnector] = []
        var previousNodes = firstRoundNodes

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

                let frame = CGRect(x: x, y: destinationBottom - style.slotHeight, width: style.slotWidth, height: style.slotHeight)
                let competitor = advancedCompetitor(top: topFeeder.competitor, bottom: bottomFeeder.competitor)
                nodes.append(BracketSlotNode(id: UUID(), round: round, indexInRound: index, competitor: competitor, frame: frame))
                bottoms.append(destinationBottom)

                connectors.append(BracketConnector(
                    topFeederBottom: CGPoint(x: topFeeder.frame.maxX, y: topFeederBottom),
                    bottomFeederBottom: CGPoint(x: bottomFeeder.frame.maxX, y: bottomFeederBottom),
                    destinationBottom: CGPoint(x: frame.minX, y: destinationBottom)
                ))
            }

            rounds.append(nodes)
            previousNodes = nodes
            previousBottoms = bottoms
        }

        let width = style.canvasMargin * 2 + CGFloat(roundCount) * style.slotWidth + CGFloat(roundCount - 1) * style.horizontalSpacing
        let height = style.canvasMargin * 2 + CGFloat(field.count) * style.slotHeight + CGFloat(field.count - 1) * style.verticalSpacing

        return BracketLayout(rounds: rounds, connectors: connectors, canvasSize: CGSize(width: width, height: height))
    }

    /// A bye auto-advances its opponent with no score; two live (or two TBD) competitors
    /// leave the destination slot empty until a result is entered.
    private static func advancedCompetitor(top: BracketCompetitor?, bottom: BracketCompetitor?) -> BracketCompetitor? {
        switch (top, bottom) {
        case let (.some(top), .some(bottom)) where top.isBye && bottom.isBye:
            return .bye()
        case let (.some(top), .some(bottom)) where top.isBye:
            return bottom
        case let (.some(top), .some(bottom)) where bottom.isBye:
            return top
        default:
            return nil
        }
    }
}
