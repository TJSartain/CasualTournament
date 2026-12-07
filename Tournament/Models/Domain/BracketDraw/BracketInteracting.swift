//
//  BracketInteracting.swift
//  Casual Tournament
//

import Foundation

/// Shared contract for anything that drives a tap-to-decide bracket drawing —
/// implemented by `BracketDrawViewModel` (the in-memory demo) and `TournamentViewModel`
/// (a persisted tournament), and consumed by `BracketInteractiveCanvasView` so neither
/// duplicates the tap/confirm/score UI.
@MainActor
protocol BracketInteracting: AnyObject {
    var layout: BracketLayout { get }
    var style: BracketStyle { get }

    /// Read-only lookup for the tap-confirmation UI — see `BracketSlotMatchInfo`.
    func matchInfo(for node: BracketSlotNode) -> BracketSlotMatchInfo?
    /// Clears a match's result and score; everything downstream reverts along with it.
    func undoResult(_ matchID: BracketMatchID)
    /// Records `winner` as the winner of `matchID` with the given score, if any —
    /// scoring is optional, since whoever this call names as `winner` is final either way.
    func recordWin(matchID: BracketMatchID, winner: BracketCompetitor, winnerScore: Int?, loserScore: Int?)
}
