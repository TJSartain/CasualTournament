//
//  BracketMatchID.swift
//  Casual Tournament
//

import Foundation

/// Which of the three small brackets a drawn match or slot belongs to.
enum BracketSection: Hashable, CaseIterable, Sendable {
    case winners
    case losers
    case finals

    var title: String {
        switch self {
        case .winners: "Winners"
        case .losers: "Losers"
        case .finals: "Finals"
        }
    }
}

/// Identifies one match within a `BracketSection`'s column layout — `column` is the
/// 0-based column index within that section (winners-bracket round, losers-bracket
/// column, or finals game), `index` is the match's 0-based position within the column.
struct BracketMatchID: Hashable, Sendable {
    let section: BracketSection
    let column: Int
    let index: Int
}

/// Whether a competitor's result in a given match has been decided yet, and if so, how.
enum SlotOutcome: Sendable {
    case undecided
    case won
    case lost
}
