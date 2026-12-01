//
//  AppCoordinatorTests.swift
//  CasualTournamentTests
//

import Foundation
import SwiftUI
import Testing
@testable import Casual_Tournament

@MainActor
struct AppCoordinatorTests {

    @Test func showCreateAndShowHistoryPushOntoTheStack() {
        // Given
        let sut = AppCoordinator()
        #expect(sut.path.isEmpty)

        // When
        sut.showCreate()

        // Then
        #expect(sut.path.count == 1)

        // When
        sut.showHistory()

        // Then
        #expect(sut.path.count == 2)
    }

    @Test func openTournamentPushesOnTopWithoutReplacing() {
        // Given
        let sut = AppCoordinator()
        sut.showHistory()
        #expect(sut.path.count == 1)
        let tournament = Tournament(name: "Cup", location: "Gym", date: .now)

        // When
        sut.openTournament(tournament)

        // Then
        #expect(sut.path.count == 2)
    }

    @Test func beginTournamentReplacesTheCreateScreen() {
        // Given
        let sut = AppCoordinator()
        sut.showCreate()
        #expect(sut.path.count == 1)
        let tournament = Tournament(name: "Cup", location: "Gym", date: .now)

        // When
        sut.beginTournament(tournament)

        // Then — Create was replaced, not pushed on top of
        #expect(sut.path.count == 1)
    }

    @Test func popToRootClearsTheStack() {
        // Given
        let sut = AppCoordinator()
        sut.showCreate()
        sut.showHistory()
        #expect(sut.path.count == 2)

        // When
        sut.popToRoot()

        // Then
        #expect(sut.path.isEmpty)
    }
}
