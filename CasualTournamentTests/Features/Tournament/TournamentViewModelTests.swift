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
        return LiveTournamentService().createTournament(
            name: "Cup", location: "Gym", date: .now, teams: inputs,
            isDoubleElimination: true, thirdPlaceRanking: .thirdAndFourth
        )
    }

    private func makePersistenceService() -> PersistenceService {
        let container = try! ModelContainer(
            for: Tournament.self, Team.self, Game.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return PersistenceService(modelContainer: container)
    }

    private func makeViewModel(_ tournament: Tournament) -> TournamentViewModel {
        TournamentViewModel(tournament: tournament, tournamentService: LiveTournamentService(), persistenceService: makePersistenceService())
    }

    @Test func recordingAWinUpdatesTheLayoutWithItsScore() {
        // Given
        let tournament = makeTournament()
        let sut = makeViewModel(tournament)
        let node = sut.layout.rounds[0][0]
        let info = sut.matchInfo(for: node)!

        // When
        sut.recordWin(matchID: info.matchID, winner: info.competitor, winnerScore: 2, loserScore: 1)

        // Then
        #expect(sut.layout.rounds[0][0].outcome == .won)
        #expect(sut.layout.rounds[0][0].competitor?.score == 2)
    }

    @Test func undoResultClearsTheResult() {
        // Given
        let tournament = makeTournament()
        let sut = makeViewModel(tournament)
        let node = sut.layout.rounds[0][0]
        let info = sut.matchInfo(for: node)!
        sut.recordWin(matchID: info.matchID, winner: info.competitor, winnerScore: 2, loserScore: 1)
        #expect(sut.layout.rounds[0][0].outcome == .won)

        // When
        sut.undoResult(info.matchID)

        // Then
        #expect(sut.layout.rounds[0][0].outcome == .undecided)
    }

    @Test func matchInfoReturnsNilAndShowsAnAlertAfterTheTournamentEnded() {
        // Given
        let tournament = makeTournament()
        let sut = makeViewModel(tournament)
        tournament.winner = tournament.teams.first

        // When
        let info = sut.matchInfo(for: sut.layout.rounds[0][0])

        // Then
        #expect(info == nil)
        #expect(sut.alertMessage == "Cup has already ended.\nNo changes allowed.")
    }

    @Test func hasEndedReflectsTheTournamentsWinner() {
        // Given
        let tournament = makeTournament()
        let sut = makeViewModel(tournament)

        // Then
        #expect(sut.hasEnded == false)
        tournament.winner = tournament.teams.first
        #expect(sut.hasEnded == true)
    }

    @Test func switchingSectionShowsTheEliminationBracketLayout() {
        // Given — 8 teams: the Championship bracket is rounds [8, 4, 2, 1]
        let tournament = makeTournament()
        let sut = makeViewModel(tournament)
        #expect(sut.layout.rounds.map(\.count) == [8, 4, 2, 1])

        // When
        sut.selectedSection = .losers

        // Then — the Elimination bracket has its own, different shape
        #expect(sut.layout.rounds.map(\.count) == [4, 4, 2, 2, 1])
    }
}
