//
//  Team.swift
//  Casual Tournament
//

import Foundation
import SwiftData

// @Model types are not Sendable and stay MainActor-confined; SwiftData has no
// Sendable story for live model objects yet.
@Model
final class Team {
    var name: String
    var orderIndex: Int
    var topColorHex: String?
    var bottomColorHex: String?

    /// Stable identity bridging this persisted team to `BracketCompetitor.id` and to
    /// the `results`/`scores` dictionary keys `DoubleEliminationBuilder` works with —
    /// assigned once at creation and never reassigned.
    var competitorID: UUID = UUID()

    // Inverse of Tournament.teams — the only relationship Team participates in.
    var tournament: Tournament?

    init(name: String, orderIndex: Int, topColorHex: String? = nil, bottomColorHex: String? = nil) {
        self.name = name
        self.orderIndex = orderIndex
        self.topColorHex = topColorHex
        self.bottomColorHex = bottomColorHex
    }

    /// Placeholder opponent inserted to pad the bracket out to a power of two.
    var isBye: Bool { name == "bye" }
}
