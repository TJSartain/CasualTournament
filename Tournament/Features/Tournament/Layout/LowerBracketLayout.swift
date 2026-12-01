//
//  LowerBracketLayout.swift
//  Casual Tournament
//

import Foundation

/// Geometry for the lower (loser's) bracket, ported verbatim from the legacy
/// `ConsolationBracketView.layoutSubviews()`. Unlike the upper bracket's simple binary
/// tree, each round here has two interleaved columns (i = 0, 1) since a loser's bracket
/// round mixes incoming losers from the upper bracket with survivors from the previous
/// loser's-bracket round.
enum LowerBracketLayout {

    struct Result {
        /// Keyed by game number, (bracketSize + 1)...(2 * bracketSize - 2).
        let gameFrames: [Int: GameFrame]
        /// Preview badge for the lower-bracket champion (the grand final's bottom slot).
        let championBadge: CGRect
        let winnerLine: (start: CGPoint, end: CGPoint)
    }

    /// The two games whose bye status determines `noTopGame`/`noBottomGame` below —
    /// read live team data for these game numbers before calling `layout(...)`.
    static func boundaryGameNumbers(bracketSize: Int, allByes: Bool) -> (top: Int, bottom: Int) {
        let teamCount = bracketSize / 2
        let gamesAtRound = teamCount / 2
        let firstGameNumber = 1 + 2 * teamCount
        let offset = allByes ? gamesAtRound : 0
        return (top: firstGameNumber + offset, bottom: firstGameNumber + gamesAtRound - 1 + offset)
    }

    /// Whether every game in the loser's bracket's first round is a bye pairing — read
    /// live team data for games (1 + 2 * (bracketSize / 2))...(+ bracketSize / 4) before
    /// calling `layout(...)`.
    static func firstRoundGameNumbers(bracketSize: Int) -> Range<Int> {
        let teamCount = bracketSize / 2
        let firstGameNumber = 1 + 2 * teamCount
        return firstGameNumber..<(firstGameNumber + teamCount / 2)
    }

    static func layout(
        bracketSize: Int,
        in bounds: CGSize,
        allByes: Bool,
        noTopGame: Bool,
        noBottomGame: Bool
    ) -> Result {
        let teamCount = bracketSize / 2
        let rounds = Int(log2(Double(teamCount)))

        let cellWidth = bounds.width / CGFloat(2 * rounds + 1 - (allByes ? 1 : 0))
        let cellHeight = bounds.height
            / CGFloat(2 * (teamCount + rounds - 2) + 1 - (allByes ? 1 : 0) - (noBottomGame ? 1 : 0))

        var frames: [Int: GameFrame] = [:]
        var gameID = 1 + 2 * teamCount
        var gamesInRound = teamCount / 2
        for r in 0..<rounds {
            for i in 0..<2 {
                for g in 0..<gamesInRound {
                    let pr1 = pow(2, Double(r + 1))
                    let pr = pow(2, Double(r))
                    let left = CGFloat(2 * r + i) * cellWidth - (allByes ? cellWidth : 0)
                    let yOffset = CGFloat(2 * (rounds - 1)) - CGFloat(i) * pr + 1
                    let yDelta = 4 * pr
                    let y = ((yOffset + CGFloat(g) * yDelta) - 0.5) * cellHeight
                    let connector = CGRect(x: left, y: y, width: cellWidth, height: CGFloat(pr1) * cellHeight)
                    let (top, bottom) = GameFrame.badges(centeredOn: connector)
                    frames[gameID] = GameFrame(connector: connector, topBadge: top, bottomBadge: bottom)
                    gameID += 1
                }
            }
            gamesInRound /= 2
        }

        let lastGameNumber = bracketSize + (bracketSize - 2) // = 2 * bracketSize - 2, the loser-bracket final
        let lastConnector = frames[lastGameNumber]?.connector ?? .zero
        let championBadge = CGRect(
            x: lastConnector.maxX + (cellWidth - BracketMetrics.teamLabelWidth) / 2,
            y: lastConnector.midY - BracketMetrics.teamLabelHeight / 2,
            width: BracketMetrics.teamLabelWidth,
            height: BracketMetrics.teamLabelHeight
        )
        let winnerLine = (
            start: CGPoint(x: lastConnector.maxX, y: lastConnector.midY),
            end: CGPoint(x: lastConnector.maxX + cellWidth, y: lastConnector.midY)
        )

        return Result(gameFrames: frames, championBadge: championBadge, winnerLine: winnerLine)
    }
}
