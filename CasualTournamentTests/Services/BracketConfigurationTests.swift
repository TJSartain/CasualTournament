//
//  BracketConfigurationTests.swift
//  CasualTournamentTests
//

import Testing
@testable import Casual_Tournament

struct BracketConfigurationTests {

    @Test func eightTeamBracketHasFifteenGames() {
        #expect(BracketConfiguration.advancements[8]?.count == 15)
        #expect(BracketConfiguration.seeds(forBracketSize: 8).count == 8)
    }

    @Test func sixteenTeamBracketHasThirtyOneGames() {
        #expect(BracketConfiguration.advancements[16]?.count == 31)
        #expect(BracketConfiguration.seeds(forBracketSize: 16).count == 16)
    }

    @Test func grandFinalAndResetSlotsAreTerminal() {
        let games = BracketConfiguration.advancements[8]!
        #expect(games[7].winnerDestination?.gameNumber == 15) // grand final (game 8) feeds the reset game
        #expect(games[14].winnerDestination == nil)           // the reset game (game 15) is terminal
        #expect(games[14].loserDestination == nil)
    }

    @Test func bracketSizeRoundsUpToNextSupportedSize() {
        #expect(BracketConfiguration.bracketSize(forTeamCount: 5) == 8)
        #expect(BracketConfiguration.bracketSize(forTeamCount: 8) == 8)
        #expect(BracketConfiguration.bracketSize(forTeamCount: 9) == 16)
        #expect(BracketConfiguration.bracketSize(forTeamCount: 16) == 16)
    }

    @Test func seedsMatchStandardSeedingOrder() {
        #expect(BracketConfiguration.seeds(forBracketSize: 8) == [1, 8, 5, 4, 3, 6, 7, 2])
        #expect(BracketConfiguration.seeds(forBracketSize: 16) == [
            1, 16, 9, 8, 5, 12, 13, 4, 3, 14, 11, 6, 7, 10, 15, 2,
        ])
    }

    @Test func seedsAreComputedForLargerUnsupportedBracketSizes() {
        #expect(BracketConfiguration.seeds(forBracketSize: 32).count == 32)
        #expect(BracketConfiguration.seeds(forBracketSize: 64).count == 64)
    }
}
