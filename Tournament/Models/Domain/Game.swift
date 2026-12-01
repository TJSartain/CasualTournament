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
    var winnerToTop: Bool
    /// Whether this game's loser advances into its destination game's top slot.
    var loserToTop: Bool

    // Inverse of Tournament.games — the only relationship Game participates in. Every
    // team/game cross-reference below is a plain Int resolved through it rather than a
    // second relationship to the same destination type (Team, or Game itself).
    var tournament: Tournament?

    private var topTeamOrderIndex: Int?
    private var bottomTeamOrderIndex: Int?
    private var winnerOrderIndex: Int?

    var winnerGameNumber: Int?
    var loserGameNumber: Int?

    init(number: Int, winnerToTop: Bool, loserToTop: Bool) {
        self.number = number
        self.winnerToTop = winnerToTop
        self.loserToTop = loserToTop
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
