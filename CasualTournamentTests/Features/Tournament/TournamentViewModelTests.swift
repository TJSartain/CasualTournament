//
//  TournamentViewModelTests.swift
//  CasualTournamentTests
//

import Foundation
import SwiftData
import Testing
@testable import Casual_Tournament

@MainActor
struct TournamentViewModelTests {

    private func makeTournament(teamNames: [String] = ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"]) -> Tournament {
        let inputs = teamNames.map { TeamInput(name: $0, topColorHex: "000000", bottomColorHex: "FFFFFF") }
        return LiveTournamentService().createTournament(name: "Cup", location: "Gym", date: .now, teams: inputs)
    }

    private func makePersistenceService() -> PersistenceService {
        let container = try! ModelContainer(
            for: Tournament.self, Team.self, Game.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return PersistenceService(modelContainer: container)
    }

    @Test func teamTappedRecordsAResultThroughTheService() {
        // Given
        let tournament = makeTournament()
        let sut = TournamentViewModel(
            tournament: tournament, tournamentService: LiveTournamentService(), persistenceService: makePersistenceService()
        )
        let game1 = sut.game(number: 1)!
        let winner = game1.topTeam!

        // When
        sut.teamTapped(winner, in: game1)

        // Then
        #expect(game1.winner == winner)
    }

    @Test func teamTappedAfterTheTournamentEndedShowsAnAlertAndDoesNothing() {
        // Given
        let tournament = makeTournament()
        let sut = TournamentViewModel(
            tournament: tournament, tournamentService: LiveTournamentService(), persistenceService: makePersistenceService()
        )
        tournament.winner = sut.game(number: 1)!.topTeam

        // When
        let game2 = sut.game(number: 2)!
        let team = game2.topTeam!
        sut.teamTapped(team, in: game2)

        // Then
        #expect(game2.winner == nil)
        #expect(sut.alertMessage == "Cup has already ended.\nNo changes allowed.")
    }

    @Test func placeholderShowsWhichGameFeedsALoserSlot() {
        // Given — game 1's loser feeds game 9's top slot (hand-traced bracket wiring)
        let tournament = makeTournament()
        let sut = TournamentViewModel(
            tournament: tournament, tournamentService: LiveTournamentService(), persistenceService: makePersistenceService()
        )

        // When / Then
        let game9 = sut.game(number: 9)!
        #expect(sut.placeholder(for: game9, top: true) == "Loser of 1")
    }

    @Test func isByeGameDetectsAPaddedBracket() {
        // Given — 5 teams padded to 8 with 3 byes
        let tournament = makeTournament(teamNames: ["T1", "T2", "T3", "T4", "T5"])
        let sut = TournamentViewModel(
            tournament: tournament, tournamentService: LiveTournamentService(), persistenceService: makePersistenceService()
        )

        // Then — game 1 pairs T1 against a bye (per the hand-traced 5-team seeding)
        #expect(sut.isByeGame(number: 1))
    }
}
