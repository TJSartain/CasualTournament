//
//  ThirdPlaceRanking.swift
//  Casual Tournament
//

import Foundation

/// Whether a double-elimination tournament formally ranks 3rd and/or 4th place in
/// its Final Results — some tournaments skip ranking 4th even though it's known
/// (the Elimination semifinal's loser), and some skip both. Irrelevant to a
/// single-elimination tournament, which never has enough games to determine either.
///
/// `String`-backed (and therefore `Codable`) so it can be stored directly as a
/// `Tournament` field.
enum ThirdPlaceRanking: String, CaseIterable, Codable, Sendable {
    case none
    case thirdOnly
    case thirdAndFourth

    var title: String {
        switch self {
        case .none: "None"
        case .thirdOnly: "3rd"
        case .thirdAndFourth: "3rd & 4th"
        }
    }
}
