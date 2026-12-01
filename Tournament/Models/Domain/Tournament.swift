//
//  Tournament.swift
//  Casual Tournament
//

import Foundation
import SwiftData

// @Model types are not Sendable and stay MainActor-confined; SwiftData has no
// Sendable story for live model objects yet.
@Model
final class Tournament {
    var name: String
    var location: String
    var date: Date

    // The only relationships in the schema: one parent-to-many-children pair per type.
    // Every other cross-reference (winner/second/third, a game's teams, game-to-game
    // links) is a plain stored Int resolved by lookup instead of a second relationship
    // to the same destination type, which kept this schema simple to reason about.
    @Relationship(deleteRule: .cascade, inverse: \Team.tournament)
    var teams: [Team] = []

    @Relationship(deleteRule: .cascade, inverse: \Game.tournament)
    var games: [Game] = []

    private var winnerOrderIndex: Int?
    private var secondOrderIndex: Int?
    private var thirdOrderIndex: Int?

    init(name: String, location: String, date: Date) {
        self.name = name
        self.location = location
        self.date = date
    }

    /// Always a power of two: team count after padding with byes.
    var bracketSize: Int { teams.count }

    func team(atOrderIndex index: Int?) -> Team? {
        guard let index else { return nil }
        return teams.first { $0.orderIndex == index }
    }

    var winner: Team? {
        get { team(atOrderIndex: winnerOrderIndex) }
        set { winnerOrderIndex = newValue?.orderIndex }
    }

    var second: Team? {
        get { team(atOrderIndex: secondOrderIndex) }
        set { secondOrderIndex = newValue?.orderIndex }
    }

    var third: Team? {
        get { team(atOrderIndex: thirdOrderIndex) }
        set { thirdOrderIndex = newValue?.orderIndex }
    }
}
