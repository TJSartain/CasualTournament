//
//  HomeViewModelTests.swift
//  CasualTournamentTests
//

import Testing
@testable import Casual_Tournament

@MainActor
struct HomeViewModelTests {

    @Test func exposesTheGivenAppNameAndCurrentVersion() {
        // Given / When
        let sut = HomeViewModel(appName: "Casual Tournament")

        // Then
        #expect(sut.appName == "Casual Tournament")
        #expect(sut.versionText == "Version \(AppVersion.current)")
    }
}
