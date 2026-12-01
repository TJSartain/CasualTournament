//
//  FinalsLayout.swift
//  Casual Tournament
//

import Foundation

/// Geometry for the two finals games, ported from the legacy
/// `FinalsBracketView.layoutSubviews()`. Legacy used a fixed 200x50 cell size, which
/// positions the grand-final box off the left edge of a phone-width portrait screen
/// (it assumed a wider/landscape display); this keeps the same 4:1 box shape and
/// side-by-side composition but caps the cell width to fit the given bounds.
enum FinalsLayout {

    static func cellSize(for bounds: CGSize) -> CGSize {
        let width = min(200, bounds.width / 3)
        return CGSize(width: width, height: width / 4)
    }

    struct Result {
        /// Game number == bracketSize: upper-bracket champion vs. lower-bracket champion.
        let grandFinal: GameFrame
        /// Game number == 2 * bracketSize - 1: the "if necessary" bracket-reset decider.
        let bracketReset: GameFrame
        /// Preview badge for the overall tournament winner, shown past the reset game.
        let winnerBadge: CGRect
        let firstPlaceMedalCenter: (afterReset: CGPoint, afterGrandFinalOnly: CGPoint)
        let secondPlaceMedalCenter: (resetWonByTop: CGPoint, resetWonByBottom: CGPoint, grandFinalOnly: CGPoint)
    }

    static func layout(in bounds: CGSize) -> Result {
        let cell = cellSize(for: bounds)
        let labelW = BracketMetrics.teamLabelWidth
        let labelH = BracketMetrics.teamLabelHeight

        let grandFinalConnector = CGRect(
            x: (bounds.width - cell.width) / 2 - cell.width,
            y: bounds.height / 2 - 3 * cell.height,
            width: cell.width,
            height: 4 * cell.height
        )
        let (grandFinalTop, grandFinalBottom) = GameFrame.badges(centeredOn: grandFinalConnector)
        let grandFinal = GameFrame(connector: grandFinalConnector, topBadge: grandFinalTop, bottomBadge: grandFinalBottom)

        let resetConnector = CGRect(
            x: (bounds.width - cell.width) / 2,
            y: bounds.height / 2 - cell.height,
            width: cell.width,
            height: 4 * cell.height
        )
        let (resetTop, resetBottom) = GameFrame.badges(centeredOn: resetConnector)
        let bracketReset = GameFrame(connector: resetConnector, topBadge: resetTop, bottomBadge: resetBottom)

        let winnerBadge = CGRect(
            x: resetConnector.maxX + (cell.width - labelW) / 2,
            y: resetConnector.midY - labelH / 2,
            width: labelW,
            height: labelH
        )

        let firstPlaceAfterReset = CGPoint(x: resetConnector.maxX + cell.width, y: resetConnector.midY)
        let firstPlaceAfterGrandFinalOnly = CGPoint(x: grandFinalConnector.maxX + cell.width, y: grandFinalConnector.midY)
        let secondPlaceResetTop = CGPoint(x: resetConnector.maxX, y: resetConnector.maxY)
        let secondPlaceResetBottom = CGPoint(x: resetConnector.maxX, y: resetConnector.minY)
        let secondPlaceGrandFinalOnly = CGPoint(x: grandFinalConnector.maxX, y: grandFinalConnector.maxY)

        return Result(
            grandFinal: grandFinal,
            bracketReset: bracketReset,
            winnerBadge: winnerBadge,
            firstPlaceMedalCenter: (afterReset: firstPlaceAfterReset, afterGrandFinalOnly: firstPlaceAfterGrandFinalOnly),
            secondPlaceMedalCenter: (
                resetWonByTop: secondPlaceResetBottom,
                resetWonByBottom: secondPlaceResetTop,
                grandFinalOnly: secondPlaceGrandFinalOnly
            )
        )
    }
}
