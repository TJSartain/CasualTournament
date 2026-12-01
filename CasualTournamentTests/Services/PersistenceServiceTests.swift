//
//  PersistenceServiceTests.swift
//  CasualTournamentTests
//

import Foundation
import SwiftData
import Testing
@testable import Casual_Tournament

@MainActor
struct PersistenceServiceTests {

    private func makeService() -> PersistenceService {
        let container = try! ModelContainer(
            for: Tournament.self, Team.self, Game.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return PersistenceService(modelContainer: container)
    }

    @Test func insertedTournamentsAreFetchedSortedByDateDescending() {
        // Given
        let sut = makeService()
        let older = Tournament(name: "Older", location: "Gym", date: .now.addingTimeInterval(-86_400))
        let newer = Tournament(name: "Newer", location: "Gym", date: .now)
        sut.insert(older)
        sut.insert(newer)
        sut.save()

        // When
        let fetched = sut.fetchTournaments()

        // Then
        #expect(fetched.map(\.name) == ["Newer", "Older"])
    }

    @Test func deletedTournamentsNoLongerFetch() {
        // Given
        let sut = makeService()
        let tournament = Tournament(name: "Gone", location: "Gym", date: .now)
        sut.insert(tournament)
        sut.save()
        #expect(sut.fetchTournaments().count == 1)

        // When
        sut.delete(tournament)
        sut.save()

        // Then
        #expect(sut.fetchTournaments().isEmpty)
    }
}
