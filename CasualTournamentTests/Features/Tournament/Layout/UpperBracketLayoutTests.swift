//
//  UpperBracketLayoutTests.swift
//  CasualTournamentTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Casual_Tournament

struct UpperBracketLayoutTests {

    private func expect(_ a: CGFloat, _ b: CGFloat, tolerance: CGFloat = 0.01) -> Bool {
        abs(a - b) < tolerance
    }

    @Test func cellSizeAndFirstGameFrameForEightTeamsNoByes() {
        // Given / When
        let result = UpperBracketLayout.layout(
            bracketSize: 8, in: CGSize(width: 300, height: 600), noTopGame: false, noBottomGame: false
        )

        // Then — hand-computed: rounds=3, cellWidth=300/4=75, cellHeight=600/16=37.5
        let game1 = result.gameFrames[1]!.connector
        #expect(expect(game1.minX, 0))
        #expect(expect(game1.minY, 37.5))
        #expect(expect(game1.width, 75))
        #expect(expect(game1.height, 75))
    }

    @Test func lastGameAndChampionBadgeForEightTeamsNoByes() {
        // Given / When
        let result = UpperBracketLayout.layout(
            bracketSize: 8, in: CGSize(width: 300, height: 600), noTopGame: false, noBottomGame: false
        )

        // Then — game 7 (the single-elim final) sits in round 2 at x=150, y=150, 75x300
        let game7 = result.gameFrames[7]!.connector
        #expect(expect(game7.minX, 150))
        #expect(expect(game7.minY, 150))
        #expect(expect(game7.width, 75))
        #expect(expect(game7.height, 300))

        // Champion badge sits past game 7's right edge, vertically centered on it
        #expect(expect(result.championBadge.midX, 225 + (75 - BracketMetrics.teamLabelWidth) / 2 + BracketMetrics.teamLabelWidth / 2))
        #expect(expect(result.championBadge.midY, 300))
    }

    @Test func narrowerBracketHasFewerRoundsAndGames() {
        // Given / When
        let result = UpperBracketLayout.layout(
            bracketSize: 16, in: CGSize(width: 400, height: 800), noTopGame: false, noBottomGame: false
        )

        // Then
        #expect(result.gameFrames.count == 15) // bracketSize - 1
        #expect(result.gameFrames.keys.sorted() == Array(1...15))
    }

    @Test func noTopGameCompressesCellHeight() {
        // Given / When
        let withoutCompensation = UpperBracketLayout.layout(
            bracketSize: 8, in: CGSize(width: 300, height: 600), noTopGame: false, noBottomGame: false
        )
        let withTopGameHidden = UpperBracketLayout.layout(
            bracketSize: 8, in: CGSize(width: 300, height: 600), noTopGame: true, noBottomGame: false
        )

        // Then — hiding a row means the remaining rows get slightly taller cells
        let plainHeight = withoutCompensation.gameFrames[1]!.connector.height
        let compensatedHeight = withTopGameHidden.gameFrames[1]!.connector.height
        #expect(compensatedHeight > plainHeight)
    }
}
