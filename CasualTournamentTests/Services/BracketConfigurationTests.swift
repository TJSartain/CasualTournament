//
//  BracketConfigurationTests.swift
//  CasualTournamentTests
//

import Testing
@testable import Casual_Tournament

struct BracketConfigurationTests {

    @Test func eightTeamBracketHasFifteenGames() {
        #expect(BracketConfiguration.advancements[8]?.count == 15)
        #expect(BracketConfiguration.seeds[8]?.count == 8)
    }

    @Test func sixteenTeamBracketHasThirtyOneGames() {
        #expect(BracketConfiguration.advancements[16]?.count == 31)
        #expect(BracketConfiguration.seeds[16]?.count == 16)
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
}
