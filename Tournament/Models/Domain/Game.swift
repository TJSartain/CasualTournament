//
//  Game.swift
//  Casual Tournament
//

import Foundation
import SwiftData

// @Model types are not Sendable and stay MainActor-confined; SwiftData has no
// Sendable story for live model objects yet.
@Model
final class Game {
    var number: Int

    /// Whether this game's winner advances into its destination game's top slot.
    var winnerToTop: Bool = false
    /// Whether this game's loser advances into its destination game's top slot.
    var loserToTop: Bool = false

    // Inverse of Tournament.games — the only relationship Game participates in. Every
    // team/game cross-reference below is a plain Int resolved through it rather than a
    // second relationship to the same destination type (Team, or Game itself).
    var tournament: Tournament?

    private var topTeamOrderIndex: Int?
    private var bottomTeamOrderIndex: Int?
    private var winnerOrderIndex: Int?

    var winnerGameNumber: Int?
    var loserGameNumber: Int?

    /// Which match this persists a decided result for — see `BracketMatchID`. One
    /// `Game` row exists per decided match; undoing a result deletes the row rather
    /// than clearing these fields. `nil` for a game created by the legacy flow, which
    /// instead wires games together via `winnerGameNumber`/`loserGameNumber`.
    var section: BracketSection?
    var column: Int?
    var index: Int?
    /// `Team.competitorID` of this match's winner.
    var winnerCompetitorID: UUID?
    var winnerScore: Int?
    var loserScore: Int?

    init(number: Int, winnerToTop: Bool, loserToTop: Bool) {
        self.number = number
        self.winnerToTop = winnerToTop
        self.loserToTop = loserToTop
    }

    /// Creates a persisted decided-result record for `matchID` — the shape the new,
    /// Bracket-Draw-backed tournament flow uses (see `TournamentService`). `number` is
    /// just a stable per-tournament insertion id here, not consulted for any wiring.
    /// The score is optional — scoring itself is optional for this flow.
    init(number: Int, matchID: BracketMatchID, winnerCompetitorID: UUID, winnerScore: Int?, loserScore: Int?) {
        self.number = number
        self.section = matchID.section
        self.column = matchID.column
        self.index = matchID.index
        self.winnerCompetitorID = winnerCompetitorID
        self.winnerScore = winnerScore
        self.loserScore = loserScore
    }

    /// Reconstructs the `BracketMatchID` this game persists a result for — see the
    /// matching initializer above. `nil` for a legacy game.
    var matchID: BracketMatchID? {
        guard let section, let column, let index else { return nil }
        return BracketMatchID(section: section, column: column, index: index)
    }

    var topTeam: Team? { tournament?.team(atOrderIndex: topTeamOrderIndex) }
    var bottomTeam: Team? { tournament?.team(atOrderIndex: bottomTeamOrderIndex) }

    var winner: Team? {
        get { tournament?.team(atOrderIndex: winnerOrderIndex) }
        set { winnerOrderIndex = newValue?.orderIndex }
    }

    var winnerGame: Game? {
        guard let number = winnerGameNumber else { return nil }
        return tournament?.games.first { $0.number == number }
    }

    var loserGame: Game? {
        guard let number = loserGameNumber else { return nil }
        return tournament?.games.first { $0.number == number }
    }

    func setTeam(_ team: Team?, top: Bool) {
        if top {
            topTeamOrderIndex = team?.orderIndex
        } else {
            bottomTeamOrderIndex = team?.orderIndex
        }
    }
}
