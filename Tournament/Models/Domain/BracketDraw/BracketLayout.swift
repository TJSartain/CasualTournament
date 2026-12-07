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
    /// The same match's human-facing label — sequential numbers for the Championship
    /// bracket (and the Finals, which continues that sequence), sequential letters for
    /// the Elimination bracket (see `DoubleEliminationBuilder.letterLabel(_:)`). `nil`
    /// alongside `matchID`, for a terminal (champion) slot.
    var matchLabel: String? = nil
    /// Text shown in place of "TBD" while the slot has no competitor yet, e.g. "Loser
    /// of Game 2" or "Championship Champion".
    var placeholder: String? = nil
    /// Whether this slot's competitor has been decided as the winner or loser of
    /// `matchID` — drives the bold/dim styling that distinguishes a decided result
    /// from one still awaiting a tap.
    var outcome: SlotOutcome = .undecided
}

/// The connecting lines from a pair of round `r` slots into their round `r+1`
/// destination, anchored to each slot's bottom border per the bracket's visual style.
struct BracketConnector: Equatable {
    let topFeederBottom: CGPoint
    let bottomFeederBottom: CGPoint
    let destinationBottom: CGPoint
    /// The label of the match whose two feeder slots this connector joins — drawn
    /// tucked beside the T-junction where the destination stub meets the vertical bar,
    /// vertically centered between the two feeders' bottom borders (which is exactly
    /// `destinationBottom.y`, by construction). `nil` for a purely decorative
    /// advancement line (e.g. a bracket champion carried across the Finals canvas)
    /// that isn't a real game.
    var matchLabel: String? = nil
}

/// One row of the tournament's final standings — see `BracketLayout.finalResults`.
struct BracketPlacement: Equatable {
    let place: Int
    let competitor: BracketCompetitor?
    /// e.g. "W-16", "L-16", "L-D" — which game this competitor's placement came from.
    let sourceLabel: String
}

/// The 1st–4th place summary shown below the Finals bracket, positioned in the same
/// canvas coordinate space as the rest of the drawing.
struct BracketFinalResults: Equatable {
    let frame: CGRect
    let placements: [BracketPlacement]
}

/// A fully computed bracket drawing: every slot's frame and every connector's points,
/// plus the natural size of the whole canvas. Sized to its content, not to any screen.
struct BracketLayout: Equatable {
    let rounds: [[BracketSlotNode]]
    let connectors: [BracketConnector]
    let canvasSize: CGSize
    /// Only set on the Finals bracket's layout, once the field is big enough to
    /// contest 3rd/4th place at all.
    var finalResults: BracketFinalResults? = nil

    static let empty = BracketLayout(rounds: [], connectors: [], canvasSize: .zero)
}
