//
//  BracketSlotMatchInfo.swift
//  Casual Tournament
//

import Foundation

/// Everything a tap-to-decide UI needs about the match a tapped slot belongs to —
/// read-only, decides nothing. See `BracketInteracting.matchInfo(for:)`.
struct BracketSlotMatchInfo: Equatable, Identifiable {
    let matchID: BracketMatchID
    let competitor: BracketCompetitor
    let opponent: BracketCompetitor
    let hasExistingResult: Bool

    var id: BracketMatchID { matchID }
}
