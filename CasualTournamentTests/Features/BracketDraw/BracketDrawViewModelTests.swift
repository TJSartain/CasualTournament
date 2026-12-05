//
//  BracketDrawViewModelTests.swift
//  CasualTournamentTests
//

import CoreGraphics
import Testing
@testable import Casual_Tournament

@MainActor
struct BracketDrawViewModelTests {

    @Test func noInputDefaultsToAnEightCompetitorBracket() {
        // Given / When
        let sut = BracketDrawViewModel()

        // Then
        #expect(sut.layout.rounds.first?.count == 8)
    }

    @Test func competitorCountOnlyStillDrawsABracket() {
        // Given / When
        let sut = BracketDrawViewModel(competitorCount: 5)

        // Then — rounds up to the next power of two
        #expect(sut.layout.rounds.first?.count == 8)
    }

    @Test func competitorListDrawsTheGivenField() {
        // Given
        var competitors: [BracketCompetitor] = []
        for seed in 1 ... 4 {
            let name = "Team \(seed)"
            competitors.append(BracketCompetitor(name: name, seed: seed))
        }

        // When
        let sut = BracketDrawViewModel(competitors: competitors)

        // Then
        #expect(sut.layout.rounds.first?.count == 4)
        #expect(sut.layout.rounds.first?.filter { $0.competitor?.isBye == false }.count == 4)
    }

    @Test func changingCompetitorCountImmediatelyRebuildsTheDrawing() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 8)
        #expect(sut.layout.rounds.first?.count == 8)

        // When
        sut.competitorCount = 16

        // Then
        #expect(sut.layout.rounds.first?.count == 16)
    }

    @Test func competitorCountIsClampedToTheSupportedRange() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 8)

        // When
        sut.competitorCount = 0

        // Then
        #expect(sut.competitorCount == BracketDrawBuilder.competitorCountRange.lowerBound)

        // When
        sut.competitorCount = 1000

        // Then
        #expect(sut.competitorCount == BracketDrawBuilder.competitorCountRange.upperBound)
    }

    @Test func changingStyleRebuildsTheLayout() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 8)
        let originalWidth = sut.layout.canvasSize.width

        // When
        var style = sut.style
        style.horizontalSpacing += 200
        sut.style = style

        // Then
        #expect(sut.layout.canvasSize.width > originalWidth)
    }

    @Test func switchingSectionShowsTheLosersBracketLayout() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        #expect(sut.layout.rounds.map(\.count) == [4, 2, 1])

        // When
        sut.selectedSection = .losers

        // Then
        #expect(sut.layout.rounds.map(\.count) == [2, 2, 1])
    }

    @Test func tappingALiveCompetitorAdvancesThemAndDropsTheOpponentIntoTheLosersBracket() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        let match = sut.layout.rounds[0]
        let loserID = match[1].competitor?.id

        // When
        sut.competitorTapped(match[0])

        // Then
        #expect(sut.layout.rounds[0][0].outcome == .won)
        #expect(sut.layout.rounds[0][1].outcome == .lost)

        sut.selectedSection = .losers
        #expect(sut.layout.rounds[0].contains { $0.competitor?.id == loserID })
    }

    @Test func tappingTheWinnerAgainUndoesTheResult() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        let node = sut.layout.rounds[0][0]
        sut.competitorTapped(node)
        #expect(sut.layout.rounds[0][0].outcome == .won)

        // When
        sut.competitorTapped(node)

        // Then
        #expect(sut.layout.rounds[0][0].outcome == .undecided)
    }

    @Test func changingCompetitorCountClearsDecidedResults() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        sut.competitorTapped(sut.layout.rounds[0][0])
        #expect(sut.layout.rounds[0][0].outcome == .won)

        // When
        sut.competitorCount = 8

        // Then
        #expect(sut.layout.rounds.flatMap { $0 }.allSatisfy { $0.outcome == .undecided })
    }
}
