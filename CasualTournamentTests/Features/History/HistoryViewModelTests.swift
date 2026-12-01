//
//  HistoryViewModelTests.swift
//  CasualTournamentTests
//

import Foundation
import SwiftData
import Testing
@testable import Casual_Tournament

@MainActor
struct HistoryViewModelTests {

    private func makePersistenceService() -> PersistenceService {
        let container = try! ModelContainer(
            for: Tournament.self, Team.self, Game.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return PersistenceService(modelContainer: container)
    }

    @Test func onAppearLoadsPersistedTournaments() {
        // Given
        let persistence = makePersistenceService()
        let tournament = Tournament(name: "Cup", location: "Gym", date: .now)
        persistence.insert(tournament)
        persistence.save()
        let sut = HistoryViewModel(persistenceService: persistence)

        // When
        sut.onAppear()

        // Then
        #expect(sut.tournaments.map(\.name) == ["Cup"])
    }

    @Test func startsEmptyWhenNoTournamentsArePersisted() {
        // Given
        let sut = HistoryViewModel(persistenceService: makePersistenceService())

        // When
        sut.onAppear()

        // Then
        #expect(sut.tournaments.isEmpty)
    }

    @Test func deletingATournamentRemovesItFromTheList() {
        // Given
        let persistence = makePersistenceService()
        let tournament = Tournament(name: "Cup", location: "Gym", date: .now)
        persistence.insert(tournament)
        persistence.save()
        let sut = HistoryViewModel(persistenceService: persistence)
        sut.onAppear()
        #expect(sut.tournaments.count == 1)

        // When
        sut.deleteTournament(tournament)

        // Then
        #expect(sut.tournaments.isEmpty)
    }
}
