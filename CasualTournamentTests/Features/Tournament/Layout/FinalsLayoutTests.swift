//
//  FinalsLayoutTests.swift
//  CasualTournamentTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Casual_Tournament

struct FinalsLayoutTests {

    private func expect(_ a: CGFloat, _ b: CGFloat, tolerance: CGFloat = 0.01) -> Bool {
        abs(a - b) < tolerance
    }

    @Test func gameFramesAndWinnerBadgeForA400x400Container() {
        // Given / When — cell scales to fit: width = min(200, 400/3) = 133.333, height = width/4
        let result = FinalsLayout.layout(in: CGSize(width: 400, height: 400))
        let cellWidth: CGFloat = 400.0 / 3.0
        let cellHeight = cellWidth / 4

        // Then
        #expect(expect(result.grandFinal.connector.minX, (400 - cellWidth) / 2 - cellWidth))
        #expect(expect(result.grandFinal.connector.minY, 200 - 3 * cellHeight))
        #expect(expect(result.grandFinal.connector.width, cellWidth))
        #expect(expect(result.grandFinal.connector.height, 4 * cellHeight))

        #expect(expect(result.bracketReset.connector.minX, (400 - cellWidth) / 2))
        #expect(expect(result.bracketReset.connector.minY, 200 - cellHeight))

        let expectedWinnerBadgeMidX = result.bracketReset.connector.maxX
            + (cellWidth - BracketMetrics.teamLabelWidth) / 2
            + BracketMetrics.teamLabelWidth / 2
        #expect(expect(result.winnerBadge.midX, expectedWinnerBadgeMidX))
        #expect(expect(result.winnerBadge.midY, result.bracketReset.connector.midY))
    }

    @Test func cellSizeScalesDownToFitNarrowContainersButIsCappedForWideOnes() {
        // Given / When
        let narrow = FinalsLayout.layout(in: CGSize(width: 300, height: 300))
        let wide = FinalsLayout.layout(in: CGSize(width: 1000, height: 1000))

        // Then — narrow: width/3 < 200, so it scales down; wide: capped at 200
        #expect(expect(narrow.grandFinal.connector.width, 100))
        #expect(expect(wide.grandFinal.connector.width, 200))
    }

    @Test func connectorBoxesAlwaysFitWithinTheGivenBounds() {
        // Given / When — the actual regression this guards: a fixed 200pt cell put the
        // grand-final box ~100pt off the left edge of a phone-width screen.
        for width in [CGFloat(320), 375, 402, 430, 768, 1024] {
            let result = FinalsLayout.layout(in: CGSize(width: width, height: 600))

            // Then
            #expect(result.grandFinal.connector.minX >= -0.01, "grand final off-screen at width \(width)")
            #expect(result.bracketReset.connector.maxX <= width + 0.01, "reset game off-screen at width \(width)")
        }
    }
}
