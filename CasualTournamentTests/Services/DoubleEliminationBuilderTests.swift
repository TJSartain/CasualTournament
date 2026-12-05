//
//  DoubleEliminationBuilderTests.swift
//  CasualTournamentTests
//

import Foundation
import Testing
@testable import Casual_Tournament

struct DoubleEliminationBuilderTests {

    // MARK: - Losers bracket structure

    @Test func eightCompetitorLosersBracketHasFiveColumnsAlternatingMinorAndMajor() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 8)

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: [:], style: BracketStyle())

        // Then — minor(4), major(4), minor(2), major(2), champion(1)
        #expect(brackets.losers.rounds.map(\.count) == [4, 4, 2, 2, 1])
    }

    @Test func twoCompetitorFieldHasNoLosersBracketMatchesAtAll() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 2)

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: [:], style: BracketStyle())

        // Then — the lone winners-bracket loser is already the losers-bracket "champion"
        #expect(brackets.losers.rounds.count == 1)
        #expect(brackets.losers.rounds.first?.count == 1)
    }

    // MARK: - Dropping a loser in

    @Test func decidingARoundZeroMatchDropsItsLoserIntoTheMatchingLosersBracketSlot() {
        // Given
        let field = [
            BracketCompetitor(name: "A", seed: 1),
            BracketCompetitor(name: "B", seed: 2),
            BracketCompetitor(name: "C", seed: 3),
            BracketCompetitor(name: "D", seed: 4),
        ]
        let matchID = BracketMatchID(section: .winners, column: 0, index: 0)

        // When — A beats B
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: [matchID: field[0].id], style: BracketStyle())

        // Then — B (the loser) lands in losers-bracket column 0, slot 0
        #expect(brackets.losers.rounds.first?[0].competitor?.name == "B")
        #expect(brackets.losers.rounds.first?[0].competitor?.isBye == false)
    }

    @Test func undecidedRoundZeroMatchLeavesAPlaceholderInTheLosersBracket() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 4)

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: [:], style: BracketStyle())

        // Then
        #expect(brackets.losers.rounds.first?.first?.competitor == nil)
        #expect(brackets.losers.rounds.first?.first?.placeholder == "Loser of W1-1")
    }

    @Test func byeLoserDroppingIntoTheLosersBracketAutoAdvancesItsOpponent() {
        // Given — round-0 match 0 is a bye (so its "loser" is itself a bye); match 1 is
        // decided with a real winner, so its loser (B) is also real.
        let field = [
            BracketCompetitor(name: "A", seed: 1),
            .bye(seed: 2),
            BracketCompetitor(name: "C", seed: 3),
            BracketCompetitor(name: "B", seed: 4),
        ]
        let matchOne = BracketMatchID(section: .winners, column: 0, index: 1)

        // When — C beats B, so B is the one who drops
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: [matchOne: field[2].id], style: BracketStyle())

        // Then — losers column 0 is [bye, B]; B auto-advances past the bye into the
        // major column's bottom (survivor) slot with no tap required.
        #expect(brackets.losers.rounds[0][0].competitor?.isBye == true)
        #expect(brackets.losers.rounds[0][1].competitor?.name == "B")
        #expect(brackets.losers.rounds[1][1].competitor?.name == "B")
    }

    // MARK: - Finals

    @Test func winnersBracketChampionWinningTheGrandFinalNeedsNoReset() {
        // Given — a 2-competitor field: A beats B, then A also wins the grand final
        let field = [BracketCompetitor(name: "A", seed: 1), BracketCompetitor(name: "B", seed: 2)]
        let semiID = BracketMatchID(section: .winners, column: 0, index: 0)
        let grandFinalID = BracketMatchID(section: .finals, column: 0, index: 0)
        let results = [semiID: field[0].id, grandFinalID: field[0].id]

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then
        #expect(brackets.finals.rounds[2].first?.competitor?.name == "A")
        #expect(brackets.finals.connectors.first?.isProvisional == true)
        #expect(brackets.finals.rounds[1].allSatisfy { $0.isProvisional })
    }

    @Test func losersBracketChampionWinningTheGrandFinalRequiresABracketReset() {
        // Given — A beats B into the losers final (making B the losers-bracket
        // champion), then B upsets A in the grand final
        let field = [BracketCompetitor(name: "A", seed: 1), BracketCompetitor(name: "B", seed: 2)]
        let semiID = BracketMatchID(section: .winners, column: 0, index: 0)
        let grandFinalID = BracketMatchID(section: .finals, column: 0, index: 0)
        let resetID = BracketMatchID(section: .finals, column: 1, index: 0)
        var results = [semiID: field[0].id, grandFinalID: field[1].id]

        // When — reset not yet decided
        var brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then — reset is live (solid), but the champion isn't known yet
        #expect(brackets.finals.rounds[1].allSatisfy { $0.isProvisional == false })
        #expect(brackets.finals.rounds[2].first?.competitor == nil)

        // When — A wins the reset
        results[resetID] = field[0].id
        brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then
        #expect(brackets.finals.rounds[2].first?.competitor?.name == "A")
    }

    // MARK: - Stale result pruning

    @Test func reDecidingAnUpstreamMatchPrunesTheDownstreamResult() {
        // Given — P1 beats P2, P3 beats P4, then P1 beats P3 in the final
        let field = [
            BracketCompetitor(name: "P1", seed: 1),
            BracketCompetitor(name: "P2", seed: 2),
            BracketCompetitor(name: "P3", seed: 3),
            BracketCompetitor(name: "P4", seed: 4),
        ]
        let matchZero = BracketMatchID(section: .winners, column: 0, index: 0)
        let matchOne = BracketMatchID(section: .winners, column: 0, index: 1)
        let finalMatch = BracketMatchID(section: .winners, column: 1, index: 0)
        var results = [matchZero: field[0].id, matchOne: field[2].id, finalMatch: field[0].id]

        // When — the round-0 match is re-decided the other way, so the final's
        // stored winner (P1) is no longer one of its actual entrants (P2 vs P3)
        results[matchZero] = field[1].id
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then
        #expect(brackets.appliedResults[matchZero] == field[1].id)
        #expect(brackets.appliedResults[matchOne] == field[2].id)
        #expect(brackets.appliedResults[finalMatch] == nil)
    }
}
