//
//  BracketLayout.swift
//  Casual Tournament
//

import Foundation

/// One competitor's position within the drawn bracket.
struct BracketSlotNode: Identifiable, Equatable {
    let id: UUID
    let round: Int
    let indexInRound: Int
    var competitor: BracketCompetitor?
    var frame: CGRect
}

/// The connecting lines from a pair of round `r` slots into their round `r+1`
/// destination, anchored to each slot's bottom border per the bracket's visual style.
struct BracketConnector: Equatable {
    let topFeederBottom: CGPoint
    let bottomFeederBottom: CGPoint
    let destinationBottom: CGPoint
}

/// A fully computed bracket drawing: every slot's frame and every connector's points,
/// plus the natural size of the whole canvas. Sized to its content, not to any screen.
struct BracketLayout: Equatable {
    let rounds: [[BracketSlotNode]]
    let connectors: [BracketConnector]
    let canvasSize: CGSize

    static let empty = BracketLayout(rounds: [], connectors: [], canvasSize: .zero)
}
