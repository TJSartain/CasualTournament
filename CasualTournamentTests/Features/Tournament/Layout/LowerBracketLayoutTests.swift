//
//  LowerBracketLayoutTests.swift
//  CasualTournamentTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Casual_Tournament

struct LowerBracketLayoutTests {

    private func expect(_ a: CGFloat, _ b: CGFloat, tolerance: CGFloat = 0.01) -> Bool {
        abs(a - b) < tolerance
    }

    @Test func gameNumbersSpanTheExpectedRangeForEightTeams() {
        // Given / When — teamCount = 4, gamesInView = bracketSize - 2 = 6
        let result = LowerBracketLayout.layout(
            bracketSize: 8, in: CGSize(width: 300, height: 600),
            allByes: false, noTopGame: false, noBottomGame: false
        )

        // Then — games (bracketSize + 1)...(2 * bracketSize - 2) = 9...14
        #expect(result.gameFrames.keys.sorted() == Array(9...14))
    }

    @Test func firstAndLastGameFramesForEightTeamsNoByes() {
        // Given / When — hand-computed: cellWidth=300/5=60, cellHeight=600/9=66.667
        let result = LowerBracketLayout.layout(
            bracketSize: 8, in: CGSize(width: 300, height: 600),
            allByes: false, noTopGame: false, noBottomGame: false
        )

        // Then
        let game9 = result.gameFrames[9]!.connector
        #expect(expect(game9.minX, 0))
        #expect(expect(game9.minY, 166.667))
        #expect(expect(game9.width, 60))

        let game14 = result.gameFrames[14]!.connector // the loser-bracket final
        #expect(expect(game14.minX, 180))
        #expect(expect(game14.minY, 33.333))
        #expect(expect(game14.width, 60))
        #expect(expect(game14.height, 266.667))
    }

    @Test func boundaryGameNumbersShiftWhenAllByes() {
        // Given / When
        let withoutByes = LowerBracketLayout.boundaryGameNumbers(bracketSize: 8, allByes: false)
        let withByes = LowerBracketLayout.boundaryGameNumbers(bracketSize: 8, allByes: true)

        // Then — an all-bye first round shifts the boundary check forward by one round's games
        #expect(withByes.top > withoutByes.top)
        #expect(withByes.bottom > withoutByes.bottom)
    }

    @Test func firstRoundGameNumbersForEightTeams() {
        // Given / When
        let range = LowerBracketLayout.firstRoundGameNumbers(bracketSize: 8)

        // Then — teamCount=4, first game = 1+2*4=9, 4/2=2 games: 9..<11
        #expect(range == 9..<11)
    }
}
