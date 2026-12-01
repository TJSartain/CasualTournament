//
//  BracketDrawBuilderTests.swift
//  CasualTournamentTests
//

import CoreGraphics
import Testing
@testable import Casual_Tournament

struct BracketDrawBuilderTests {

    // MARK: - Field construction

    @Test func defaultFieldHasEightPlaceholderCompetitors() {
        // Given / When
        let field = BracketDrawBuilder.defaultField()

        // Then
        #expect(field.count == 8)
        #expect(field.allSatisfy { $0.name == nil })
    }

    @Test func countOnlyFieldPadsToNextPowerOfTwoWithByes() {
        // Given / When
        let field = BracketDrawBuilder.makeField(count: 5)

        // Then
        #expect(field.count == 8)
        #expect(field.filter(\.isBye).count == 3)
        #expect(field.filter { $0.isBye == false }.count == 5)
    }

    @Test func namedFieldPadsToNextPowerOfTwoWithByesAtSeedPositions() {
        // Given
        var competitors: [BracketCompetitor] = []
        for seed in 1 ... 3 {
            let name = "Team \(seed)"
            competitors.append(BracketCompetitor(name: name, seed: seed))
        }

        // When
        let field = BracketDrawBuilder.makeField(from: competitors)

        // Then — 3 named competitors round up to a field of 4, the rest are byes, laid
        // out in standard seeding order (1, 4, 3, 2)
        #expect(field.count == 4)
        #expect(field.filter { $0.isBye == false }.map(\.name) == ["Team 1", "Team 3", "Team 2"])

        // Seed 1 faces the lone bye in the first slot per standard seeding order
        #expect(field.first?.seed == 1)
        #expect(field.first?.isBye == false)
    }

    @Test func emptyCompetitorListFallsBackToDefaultField() {
        // Given / When
        let field = BracketDrawBuilder.makeField(from: [])

        // Then
        #expect(field.count == 8)
        #expect(field.allSatisfy { $0.name == nil })
    }

    // MARK: - Layout

    @Test func layoutHasOneRoundPerPowerOfTwoPlusTheChampionRound() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 8)

        // When
        let layout = BracketDrawBuilder.makeLayout(field: field, style: BracketStyle())

        // Then — 8 → 4 → 2 → 1 (champion)
        #expect(layout.rounds.map(\.count) == [8, 4, 2, 1])
        #expect(layout.connectors.count == 7)
    }

    @Test func sixteenCompetitorLayoutHasFiveRounds() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 16)

        // When
        let layout = BracketDrawBuilder.makeLayout(field: field, style: BracketStyle())

        // Then — 16 → 8 → 4 → 2 → 1 (champion)
        #expect(layout.rounds.map(\.count) == [16, 8, 4, 2, 1])
    }

    @Test func byeAutoAdvancesItsOpponentIntoTheNextRound() {
        // Given — only 1 real competitor in a field of 2 (the other slot is a bye)
        let field = BracketDrawBuilder.makeField(from: [BracketCompetitor(name: "Solo", seed: 1)])

        // When
        let layout = BracketDrawBuilder.makeLayout(field: field, style: BracketStyle())

        // Then
        #expect(layout.rounds.last?.first?.competitor?.name == "Solo")
    }

    @Test func twoLiveCompetitorsLeaveTheNextRoundSlotUndecided() {
        // Given
        let field = BracketDrawBuilder.makeField(from: [
            BracketCompetitor(name: "A", seed: 1),
            BracketCompetitor(name: "B", seed: 2),
        ])

        // When
        let layout = BracketDrawBuilder.makeLayout(field: field, style: BracketStyle())

        // Then
        #expect(layout.rounds.last?.first?.competitor == nil)
    }

    @Test func destinationSlotSitsAtTheMidpointOfItsFeedersBottomBorders() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 4)
        let style = BracketStyle()

        // When
        let layout = BracketDrawBuilder.makeLayout(field: field, style: style)

        // Then
        let feederBottoms = layout.rounds[0].prefix(2).map(\.frame.maxY)
        let destinationBottom = layout.rounds[1][0].frame.maxY
        #expect(destinationBottom == (feederBottoms[0] + feederBottoms[1]) / 2)
    }

    @Test func connectorsAttachExactlyToTheirFeederSlotsBottomBorders() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 8)
        let style = BracketStyle()

        // When
        let layout = BracketDrawBuilder.makeLayout(field: field, style: style)

        // Then — every connector's feeder points must land exactly on the feeder slot's
        // own bottom-right corner (frame.maxX, frame.maxY). `BracketLinesShape` strokes
        // slot borders and connectors from this same data in one pass, so any drift here
        // would show up as a visible gap or overlap between a slot's border and its
        // outgoing connector line.
        for (index, connector) in layout.connectors.enumerated() {
            let topFeeder = layout.rounds[0][index * 2]
            let bottomFeeder = layout.rounds[0][index * 2 + 1]

            #expect(connector.topFeederBottom == CGPoint(x: topFeeder.frame.maxX, y: topFeeder.frame.maxY))
            #expect(connector.bottomFeederBottom == CGPoint(x: bottomFeeder.frame.maxX, y: bottomFeeder.frame.maxY))
        }
    }

    @Test func canvasSizeGrowsWithFieldSizeAndStyle() {
        // Given
        let style = BracketStyle()

        // When
        let small = BracketDrawBuilder.makeLayout(field: BracketDrawBuilder.makeField(count: 4), style: style)
        let large = BracketDrawBuilder.makeLayout(field: BracketDrawBuilder.makeField(count: 16), style: style)

        // Then
        #expect(large.canvasSize.width > small.canvasSize.width)
        #expect(large.canvasSize.height > small.canvasSize.height)
    }
}
