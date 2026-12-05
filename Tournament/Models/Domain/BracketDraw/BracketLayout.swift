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
    /// The match this slot feeds into, if any — `nil` for a terminal (champion) slot.
    var matchID: BracketMatchID? = nil
    /// Text shown in place of "TBD" while the slot has no competitor yet, e.g. "Loser
    /// of W2-1" or "If necessary".
    var placeholder: String? = nil
    /// Whether this slot's competitor has been decided as the winner or loser of
    /// `matchID` — drives the bold/dim styling that distinguishes a decided result
    /// from one still awaiting a tap.
    var outcome: SlotOutcome = .undecided
    /// Whether this slot (and the connector leading into it) belongs to a match that
    /// isn't guaranteed to be played — the finals bracket-reset game.
    var isProvisional: Bool = false
}

/// The connecting lines from a pair of round `r` slots into their round `r+1`
/// destination, anchored to each slot's bottom border per the bracket's visual style.
struct BracketConnector: Equatable {
    let topFeederBottom: CGPoint
    let bottomFeederBottom: CGPoint
    let destinationBottom: CGPoint
    /// Whether this connector feeds the finals bracket-reset game, which is only
    /// played if the losers-bracket champion wins the grand final.
    var isProvisional: Bool = false
}

/// A fully computed bracket drawing: every slot's frame and every connector's points,
/// plus the natural size of the whole canvas. Sized to its content, not to any screen.
struct BracketLayout: Equatable {
    let rounds: [[BracketSlotNode]]
    let connectors: [BracketConnector]
    let canvasSize: CGSize

    static let empty = BracketLayout(rounds: [], connectors: [], canvasSize: .zero)
}
