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

    @Test func turningOffDoubleEliminationSwitchesAwayFromTheLosersSection() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        sut.selectedSection = .losers

        // When
        sut.isDoubleElimination = false

        // Then — nothing left to show there, so the picker falls back to Championship
        #expect(sut.selectedSection == .winners)
        #expect(sut.layout.rounds.map(\.count) == [4, 2, 1])
    }

    @Test func thirdPlaceRankingChangeRebuildsTheFinalResults() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        sut.selectedSection = .finals
        let withDefault = sut.layout.finalResults?.placements.count

        // When
        sut.thirdPlaceRanking = .none

        // Then
        #expect(sut.layout.finalResults?.placements.count == 2)
        #expect(withDefault != 2)
    }

    @Test func recordingAWinAdvancesThemAndDropsTheOpponentIntoTheLosersBracketWithScores() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        let match = sut.layout.rounds[0]
        let loserID = match[1].competitor?.id
        let info = sut.matchInfo(for: match[0])!

        // When
        sut.recordWin(matchID: info.matchID, winner: info.competitor, winnerScore: 2, loserScore: 1)

        // Then
        #expect(sut.layout.rounds[0][0].outcome == .won)
        #expect(sut.layout.rounds[0][0].competitor?.score == 2)
        #expect(sut.layout.rounds[0][1].outcome == .lost)
        #expect(sut.layout.rounds[0][1].competitor?.score == 1)

        sut.selectedSection = .losers
        #expect(sut.layout.rounds[0].contains { $0.competitor?.id == loserID })
    }

    @Test func matchInfoOffersUndoOnlyOnceAResultExists() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        let node = sut.layout.rounds[0][0]

        // Then — nothing decided yet, so there's nothing to undo
        #expect(sut.matchInfo(for: node)?.hasExistingResult == false)

        // When
        let info = sut.matchInfo(for: node)!
        sut.recordWin(matchID: info.matchID, winner: info.competitor, winnerScore: 3, loserScore: 1)

        // Then
        #expect(sut.matchInfo(for: sut.layout.rounds[0][0])?.hasExistingResult == true)
    }

    @Test func matchInfoReturnsNilForAByeMatchSinceAnAutoAdvanceCannotBeUndone() {
        // Given — 5 competitors rounds up to 8, so seed 1 draws a bye at round 0 index 0
        let sut = BracketDrawViewModel(competitorCount: 5)
        let realSlot = sut.layout.rounds[0][0]
        let byeSlot = sut.layout.rounds[0][1]
        #expect(realSlot.competitor?.isBye == false)
        #expect(byeSlot.competitor?.isBye == true)

        // Then — the auto-advance already happened with no result to undo, so neither
        // slot of the bye match offers a tap-to-decide/undo sheet
        #expect(sut.matchInfo(for: realSlot) == nil)
        #expect(sut.matchInfo(for: byeSlot) == nil)
        #expect(sut.layout.rounds[1][0].competitor?.name == realSlot.competitor?.name)
    }

    @Test func undoResultClearsTheResultAndItsScore() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        let info = sut.matchInfo(for: sut.layout.rounds[0][0])!
        sut.recordWin(matchID: info.matchID, winner: info.competitor, winnerScore: 3, loserScore: 1)
        #expect(sut.layout.rounds[0][0].outcome == .won)

        // When
        sut.undoResult(info.matchID)

        // Then
        #expect(sut.layout.rounds[0][0].outcome == .undecided)
        #expect(sut.layout.rounds[0][0].competitor?.score == nil)
        #expect(sut.matchInfo(for: sut.layout.rounds[0][0])?.hasExistingResult == false)
    }

    @Test func recordingAWinForTheOpponentFlipsAnExistingResult() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        let infoA = sut.matchInfo(for: sut.layout.rounds[0][0])!
        sut.recordWin(matchID: infoA.matchID, winner: infoA.competitor, winnerScore: 3, loserScore: 1)
        #expect(sut.layout.rounds[0][0].outcome == .won)

        // When — tap the loser's slot and record THEM as the winner instead
        let infoB = sut.matchInfo(for: sut.layout.rounds[0][1])!
        sut.recordWin(matchID: infoB.matchID, winner: infoB.competitor, winnerScore: 2, loserScore: 0)

        // Then
        #expect(sut.layout.rounds[0][1].outcome == .won)
        #expect(sut.layout.rounds[0][1].competitor?.score == 2)
        #expect(sut.layout.rounds[0][0].outcome == .lost)
        #expect(sut.layout.rounds[0][0].competitor?.score == 0)
    }

    @Test func undoingAnEarlyRoundClearsEverythingDownstream() {
        // Given — decide both round-0 games and the final
        let sut = BracketDrawViewModel(competitorCount: 4)
        let gameA = sut.matchInfo(for: sut.layout.rounds[0][0])!
        sut.recordWin(matchID: gameA.matchID, winner: gameA.competitor, winnerScore: 2, loserScore: 1)
        let gameB = sut.matchInfo(for: sut.layout.rounds[0][2])!
        sut.recordWin(matchID: gameB.matchID, winner: gameB.competitor, winnerScore: 2, loserScore: 1)
        let final = sut.matchInfo(for: sut.layout.rounds[1][0])!
        sut.recordWin(matchID: final.matchID, winner: final.competitor, winnerScore: 3, loserScore: 2)
        #expect(sut.layout.rounds[1][0].outcome == .won)
        #expect(sut.layout.rounds[1][0].competitor?.score == 3)

        // When — undo the very first game
        sut.undoResult(gameA.matchID)

        // Then — the final, which depended on gameA's winner, reverts to fully
        // undecided (no competitor, no score) even though it was never touched
        // directly — every builder re-derives from scratch on every rebuild
        #expect(sut.layout.rounds[1][0].competitor == nil)
        #expect(sut.layout.rounds[1][0].outcome == .undecided)
    }

    @Test func changingCompetitorCountClearsDecidedResults() {
        // Given
        let sut = BracketDrawViewModel(competitorCount: 4)
        let info = sut.matchInfo(for: sut.layout.rounds[0][0])!
        sut.recordWin(matchID: info.matchID, winner: info.competitor, winnerScore: 2, loserScore: 0)
        #expect(sut.layout.rounds[0][0].outcome == .won)

        // When
        sut.competitorCount = 8

        // Then
        #expect(sut.layout.rounds.flatMap { $0 }.allSatisfy { $0.outcome == .undecided })
    }
}
