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

    /// Format options, fixed at creation — see `DoubleEliminationBuilder.makeBrackets`.
    var isDoubleElimination: Bool = true
    var thirdPlaceRanking: ThirdPlaceRanking = ThirdPlaceRanking.thirdAndFourth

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

    /// Final placements, resolved by `Team.competitorID` — the `BracketCompetitor.id`
    /// that `DoubleEliminationBuilder`'s `BracketPlacement`s carry. Set once the
    /// rebuilt bracket reports a champion; see `TournamentService`.
    private var winnerCompetitorID: UUID?
    private var secondCompetitorID: UUID?
    private var thirdCompetitorID: UUID?
    private var fourthCompetitorID: UUID?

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

    func team(withCompetitorID id: UUID?) -> Team? {
        guard let id else { return nil }
        return teams.first { $0.competitorID == id }
    }

    var winner: Team? {
        get { team(withCompetitorID: winnerCompetitorID) }
        set { winnerCompetitorID = newValue?.competitorID }
    }

    var second: Team? {
        get { team(withCompetitorID: secondCompetitorID) }
        set { secondCompetitorID = newValue?.competitorID }
    }

    var third: Team? {
        get { team(withCompetitorID: thirdCompetitorID) }
        set { thirdCompetitorID = newValue?.competitorID }
    }

    var fourth: Team? {
        get { team(withCompetitorID: fourthCompetitorID) }
        set { fourthCompetitorID = newValue?.competitorID }
    }
}
