//
//  TournamentServiceTests.swift
//  CasualTournamentTests
//

import Foundation
import Testing
@testable import Casual_Tournament

@MainActor
struct TournamentServiceTests {

    // MARK: - Helpers

    private let sut = LiveTournamentService()

    private func teamInputs(named names: [String]) -> [TeamInput] {
        names.map { TeamInput(name: $0, topColorHex: "000000", bottomColorHex: "FFFFFF") }
    }

    private func game(_ number: Int, in tournament: Tournament) -> Game {
        tournament.games.first { $0.number == number }!
    }

    private func team(_ name: String, in tournament: Tournament) -> Team {
        tournament.teams.first { $0.name == name }!
    }

    // MARK: - Creation / seeding

    @Test func eightTeamsSeedIntoStandardFirstRoundPairings() {
        // Given / When
        let tournament = sut.createTournament(
            name: "Test Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"])
        )

        // Then — standard 8-team seeding: 1v8, 5v4, 3v6, 7v2
        #expect(tournament.bracketSize == 8)
        #expect(tournament.games.count == 15)
        #expect(game(1, in: tournament).topTeam?.name == "T1")
        #expect(game(1, in: tournament).bottomTeam?.name == "T8")
        #expect(game(2, in: tournament).topTeam?.name == "T5")
        #expect(game(2, in: tournament).bottomTeam?.name == "T4")
        #expect(game(3, in: tournament).topTeam?.name == "T3")
        #expect(game(3, in: tournament).bottomTeam?.name == "T6")
        #expect(game(4, in: tournament).topTeam?.name == "T7")
        #expect(game(4, in: tournament).bottomTeam?.name == "T2")
    }

    @Test func fewerThanBracketSizeTeamsArePaddedWithByes() {
        // Given / When
        let tournament = sut.createTournament(
            name: "Small Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5"])
        )

        // Then
        #expect(tournament.bracketSize == 8)
        #expect(tournament.teams.filter(\.isBye).count == 3)
    }

    @Test func byeGamesAutoResolveOnCreationIncludingCascadedByes() {
        // Given / When — 5 real teams seeded against 3 byes (see hand trace in review notes)
        let tournament = sut.createTournament(
            name: "Small Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5"])
        )

        // Then — games 1, 3, 4 pair a real team against a bye and auto-resolve
        #expect(game(1, in: tournament).winner?.name == "T1")
        #expect(game(3, in: tournament).winner?.name == "T3")
        #expect(game(4, in: tournament).winner?.name == "T2")
        // Game 2 (T5 vs T4) has no bye and stays pending
        #expect(game(2, in: tournament).winner == nil)
        // Game 10 receives the losers of games 3 and 4, both byes — it cascades to a bye "winner"
        #expect(game(10, in: tournament).winner?.isBye == true)
    }

    // MARK: - Result propagation

    @Test func changingAnEarlierResultClearsDownstreamGames() {
        // Given
        let tournament = sut.createTournament(
            name: "Test Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"])
        )
        let t1 = team("T1", in: tournament)
        let t8 = team("T8", in: tournament)
        sut.recordResult(winner: t1, in: game(1, in: tournament), tournament: tournament)
        #expect(game(5, in: tournament).topTeam?.name == "T1")

        // When — overturn the result
        sut.recordResult(winner: t8, in: game(1, in: tournament), tournament: tournament)

        // Then — game 1 now reflects the new winner, and the downstream slot it fed is cleared then reset
        #expect(game(1, in: tournament).winner?.name == "T8")
        #expect(game(5, in: tournament).topTeam?.name == "T8")
        #expect(game(9, in: tournament).topTeam?.name == "T1")
    }

    @Test func hasEndedReflectsWhetherATournamentWinnerIsSet() {
        // Given
        let tournament = sut.createTournament(
            name: "Test Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"])
        )

        // Then
        #expect(sut.hasEnded(tournament) == false)
        tournament.winner = team("T1", in: tournament)
        #expect(sut.hasEnded(tournament) == true)
    }

    // MARK: - Grand final / bracket reset

    /// Plays the upper bracket through to the grand final with no upsets, matching the
    /// hand-traced bracket in the review notes: T1 reaches game 8 as the upper-bracket
    /// champion, T3 as the lower-bracket champion, with T8 eliminated in the loser final.
    private func playToGrandFinal(_ tournament: Tournament) {
        func win(_ name: String, _ number: Int) {
            sut.recordResult(winner: team(name, in: tournament), in: game(number, in: tournament), tournament: tournament)
        }
        win("T1", 1); win("T5", 2); win("T3", 3); win("T7", 4)
        win("T1", 5); win("T3", 6); win("T8", 9); win("T6", 10)
        win("T1", 7); win("T8", 11); win("T6", 12)
        win("T8", 13)
        win("T3", 14)
    }

    @Test func upperBracketChampionWinningGrandFinalEndsTheTournamentOutright() {
        // Given
        let tournament = sut.createTournament(
            name: "Test Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"])
        )
        playToGrandFinal(tournament)
        #expect(game(8, in: tournament).topTeam?.name == "T1")
        #expect(game(8, in: tournament).bottomTeam?.name == "T3")

        // When
        sut.recordResult(winner: team("T1", in: tournament), in: game(8, in: tournament), tournament: tournament)

        // Then
        #expect(tournament.winner?.name == "T1")
        #expect(tournament.second?.name == "T3")
        #expect(tournament.third?.name == "T8")
        #expect(sut.hasEnded(tournament) == true)
    }

    @Test func lowerBracketChampionWinningGrandFinalForcesAResetGame() {
        // Given
        let tournament = sut.createTournament(
            name: "Test Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"])
        )
        playToGrandFinal(tournament)

        // When — the lower-bracket champion (bottom) upsets the first grand final
        sut.recordResult(winner: team("T3", in: tournament), in: game(8, in: tournament), tournament: tournament)

        // Then — not over yet; the reset game is seeded with T3 on top (undefeated), T1 on bottom (demoted)
        #expect(sut.hasEnded(tournament) == false)
        #expect(game(15, in: tournament).topTeam?.name == "T3")
        #expect(game(15, in: tournament).bottomTeam?.name == "T1")
    }

    @Test func upperBracketChampionReclaimingTheResetGameStillWins() {
        // Given
        let tournament = sut.createTournament(
            name: "Test Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"])
        )
        playToGrandFinal(tournament)
        sut.recordResult(winner: team("T3", in: tournament), in: game(8, in: tournament), tournament: tournament)

        // When — T1 wins the reset game
        sut.recordResult(winner: team("T1", in: tournament), in: game(15, in: tournament), tournament: tournament)

        // Then
        #expect(tournament.winner?.name == "T1")
        #expect(tournament.second?.name == "T3")
        #expect(tournament.third?.name == "T8")
    }

    @Test func lowerBracketChampionCompletingTheUpsetWinsTheReset() {
        // Given
        let tournament = sut.createTournament(
            name: "Test Cup", location: "Gym", date: .now,
            teams: teamInputs(named: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"])
        )
        playToGrandFinal(tournament)
        sut.recordResult(winner: team("T3", in: tournament), in: game(8, in: tournament), tournament: tournament)

        // When — T3 completes the upset
        sut.recordResult(winner: team("T3", in: tournament), in: game(15, in: tournament), tournament: tournament)

        // Then
        #expect(tournament.winner?.name == "T3")
        #expect(tournament.second?.name == "T1")
        #expect(tournament.third?.name == "T8")
    }
}
