//
//  CreateTournamentViewModelTests.swift
//  CasualTournamentTests
//

import Foundation
import SwiftData
import Testing
@testable import Casual_Tournament

@MainActor
struct CreateTournamentViewModelTests {

    private func makePersistenceService() -> PersistenceService {
        let container = try! ModelContainer(
            for: Tournament.self, Team.self, Game.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return PersistenceService(modelContainer: container)
    }

    private func makeViewModel(
        persistenceService: PersistenceServiceProtocol? = nil,
        onTournamentCreated: @escaping (Tournament) -> Void = { _ in }
    ) -> CreateTournamentViewModel {
        CreateTournamentViewModel(
            tournamentService: LiveTournamentService(),
            persistenceService: persistenceService ?? makePersistenceService(),
            onTournamentCreated: onTournamentCreated
        )
    }

    // MARK: - Defaults

    @Test func startsWithSevenDefaultTeamsEachWithAColor() {
        // Given / When
        let sut = makeViewModel()

        // Then
        #expect(sut.teams.count == 7)
        #expect(sut.teams.map(\.name) == ["Team 1", "Team 2", "Team 3", "Team 4", "Team 5", "Team 6", "Team 7"])
        #expect(sut.teams.allSatisfy { $0.topColorHex.isEmpty == false && $0.bottomColorHex.isEmpty == false })
    }

    @Test func defaultTeamsGetDistinctColorsFromThePalette() {
        // Given / When
        let sut = makeViewModel()

        // Then — 7 teams drawn from a 17-color palette should not collide
        let uniqueColors = Set(sut.teams.map(\.topColorHex))
        #expect(uniqueColors.count == 7)
    }

    // MARK: - Team management

    @Test func addTeamAppendsANewTeamWithAColor() {
        // Given
        let sut = makeViewModel()

        // When
        sut.addTeamTapped(named: "Wildcards")

        // Then
        #expect(sut.teams.count == 8)
        #expect(sut.teams.last?.name == "Wildcards")
        #expect(sut.teams.last?.topColorHex.isEmpty == false)
    }

    @Test func fallsBackToBlueWhenTheColorPoolIsExhausted() {
        // Given — exhaust all 17 palette colors (7 default + 10 more)
        let sut = makeViewModel()
        for n in 1...10 {
            sut.addTeamTapped(named: "Extra \(n)")
        }

        // When — the 18th team has no colors left in the pool
        sut.addTeamTapped(named: "Overflow")

        // Then
        #expect(sut.teams.last?.topColorHex == "32ACF7")
        #expect(sut.teams.last?.bottomColorHex == "055188")
    }

    @Test func renameTeamUpdatesItsName() {
        // Given
        let sut = makeViewModel()
        let team = sut.teams[0]

        // When
        sut.renameTeam(team, to: "Renamed")

        // Then
        #expect(sut.teams[0].name == "Renamed")
    }

    @Test func renameTeamIgnoresBlankNames() {
        // Given
        let sut = makeViewModel()
        let team = sut.teams[0]

        // When
        sut.renameTeam(team, to: "   ")

        // Then
        #expect(sut.teams[0].name == team.name)
    }

    @Test func deleteTeamRemovesIt() {
        // Given
        let sut = makeViewModel()
        let team = sut.teams[0]

        // When
        sut.deleteTeam(team)

        // Then
        #expect(sut.teams.contains(team) == false)
        #expect(sut.teams.count == 6)
    }

    @Test func moveTeamsReorders() {
        // Given
        let sut = makeViewModel()
        let firstTeamName = sut.teams[0].name

        // When
        sut.moveTeams(fromOffsets: [0], toOffset: 7)

        // Then
        #expect(sut.teams.last?.name == firstTeamName)
    }

    // MARK: - Validation

    @Test func beginWithBlankNameShowsAnError() {
        // Given
        var created: Tournament?
        let sut = makeViewModel(onTournamentCreated: { created = $0 })
        sut.tournamentName = "   "

        // When
        sut.beginTournamentTapped()

        // Then
        #expect(sut.errorMessage == "Please enter a name for your tournament.")
        #expect(created == nil)
    }

    @Test func beginWithTooFewTeamsShowsAnError() {
        // Given
        var created: Tournament?
        let sut = makeViewModel(onTournamentCreated: { created = $0 })
        sut.tournamentName = "Cup"
        while sut.teams.count > 4 {
            sut.deleteTeam(sut.teams[0])
        }

        // When
        sut.beginTournamentTapped()

        // Then
        #expect(sut.errorMessage != nil)
        #expect(created == nil)
    }

    @Test func beginWithTooManyTeamsShowsAnError() {
        // Given
        var created: Tournament?
        let sut = makeViewModel(onTournamentCreated: { created = $0 })
        sut.tournamentName = "Cup"
        for n in 1...10 {
            sut.addTeamTapped(named: "Extra \(n)")
        }
        #expect(sut.teams.count == 17)

        // When
        sut.beginTournamentTapped()

        // Then
        #expect(sut.errorMessage != nil)
        #expect(created == nil)
    }

    // MARK: - Begin

    @Test func beginWithValidInputCreatesAndPersistsTheTournament() {
        // Given
        let persistence = makePersistenceService()
        var created: Tournament?
        let sut = makeViewModel(persistenceService: persistence, onTournamentCreated: { created = $0 })
        sut.tournamentName = "  Casual Cup  "
        sut.location = "Community Gym"

        // When
        sut.beginTournamentTapped()

        // Then
        #expect(sut.errorMessage == nil)
        #expect(created?.name == "Casual Cup")
        #expect(persistence.fetchTournaments().map(\.name) == ["Casual Cup"])
    }
}
