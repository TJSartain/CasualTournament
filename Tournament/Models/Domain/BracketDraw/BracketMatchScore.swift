//
//  BracketMatchScore.swift
//  Casual Tournament
//

import Foundation

/// The recorded score of a decided match — kept keyed by `BracketMatchID` (alongside
/// the winner's id in the results dictionary) rather than stored on `BracketCompetitor`
/// directly, since the same competitor plays many matches with different scores as
/// they advance.
struct BracketMatchScore: Equatable, Sendable {
    let winnerScore: Int
    let loserScore: Int
}
