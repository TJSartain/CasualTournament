//
//  UpperBracketLayout.swift
//  Casual Tournament
//

import Foundation

/// Geometry for the upper (single-elimination) bracket, ported verbatim from the legacy
/// `MainBracketView.layoutSubviews()`. Games 1...(bracketSize - 1), laid out round by
/// round left to right, each round's games doubling in height as they feed the next.
enum UpperBracketLayout {

    struct Result {
        /// Keyed by game number, 1...(bracketSize - 1).
        let gameFrames: [Int: GameFrame]
        /// Preview badge for the upper-bracket champion, shown just past the final game —
        /// this is the grand final's top slot, though that game itself lives on the Finals page.
        let championBadge: CGRect
        /// The horizontal winner line from the final game out to the champion badge.
        let winnerLine: (start: CGPoint, end: CGPoint)
    }

    static func layout(bracketSize: Int, in bounds: CGSize, noTopGame: Bool, noBottomGame: Bool) -> Result {
        let rounds = Int(log2(Double(bracketSize)))
        let cellWidth = bounds.width / CGFloat(rounds + 1)
        let cellHeight = bounds.height
            / CGFloat(2 * bracketSize - (noTopGame ? 1 : 0) - (noBottomGame ? 1 : 0))

        var frames: [Int: GameFrame] = [:]
        var gameNumber = 1
        var gamesInRound = bracketSize / 2
        for r in 0..<rounds {
            for g in 0..<gamesInRound {
                let pr2 = pow(2, Double(r + 2))
                let pr1 = pow(2, Double(r + 1))
                let pr = pow(2, Double(r))
                let connector = CGRect(
                    x: CGFloat(r) * cellWidth,
                    y: (CGFloat(g) * pr2 + pr - (noTopGame ? 1 : 0)) * cellHeight,
                    width: cellWidth,
                    height: CGFloat(pr1) * cellHeight
                )
                let (top, bottom) = GameFrame.badges(centeredOn: connector)
                frames[gameNumber] = GameFrame(connector: connector, topBadge: top, bottomBadge: bottom)
                gameNumber += 1
            }
            gamesInRound /= 2
        }

        let lastGameNumber = gameNumber - 1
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
