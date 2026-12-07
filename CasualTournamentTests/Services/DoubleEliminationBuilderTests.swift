//
//  DoubleEliminationBuilderTests.swift
//  CasualTournamentTests
//

import CoreGraphics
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
        #expect(brackets.losers.rounds.first?.first?.placeholder == "Loser of Game 1")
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

    // MARK: - Cross-seeding drop-ins

    @Test func sixteenFieldCrossSeedsOnlyTheFirstDropInColumn() {
        // Given — a 16-competitor field with round-0 games 0 and 1 decided so the
        // round-2 game between their winners has two live entrants
        let field = BracketDrawBuilder.makeField(count: 16)
        let round0Game0 = BracketMatchID(section: .winners, column: 0, index: 0)
        let round0Game1 = BracketMatchID(section: .winners, column: 0, index: 1)
        let round2Game0 = BracketMatchID(section: .winners, column: 1, index: 0)
        var results: [BracketMatchID: UUID] = [round0Game0: field[0].id, round0Game1: field[2].id]

        // When — field[2] (round0Game1's winner) beats field[0] (round0Game0's
        // winner) in round 2, so field[0] is round 2's loser
        results[round2Game0] = field[2].id
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then — the loser lands in Elimination column 1's match index 2 (the
        // opposite half of the bracket), not match index 0 (a straight drop)
        #expect(brackets.losers.rounds[1][4].competitor?.id == field[0].id)
        #expect(brackets.losers.rounds[1][0].competitor?.id != field[0].id)
    }

    @Test func eightFieldDropsTheChampionshipFinalsLoserStraightDown() {
        // Given — decide every Championship game so there's a clear finals loser
        let field = BracketDrawBuilder.makeField(count: 8)
        var results: [BracketMatchID: UUID] = [
            BracketMatchID(section: .winners, column: 0, index: 0): field[0].id,
            BracketMatchID(section: .winners, column: 0, index: 1): field[2].id,
            BracketMatchID(section: .winners, column: 0, index: 2): field[4].id,
            BracketMatchID(section: .winners, column: 0, index: 3): field[6].id,
            BracketMatchID(section: .winners, column: 1, index: 0): field[0].id,
            BracketMatchID(section: .winners, column: 1, index: 1): field[4].id,
        ]

        // When — field[4] beats field[0] in the Championship final, so field[0] (the
        // finalist) is the one who drops
        results[BracketMatchID(section: .winners, column: 2, index: 0)] = field[4].id
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then — Elimination column 3 (the last major column) drops the Championship
        // finalist straight into match index 0
        #expect(brackets.losers.rounds[3][0].competitor?.id == field[0].id)
    }

    // MARK: - Game labels

    @Test func letterLabelDoublesTheLetterAfterZ() {
        #expect(DoubleEliminationBuilder.letterLabel(1) == "A")
        #expect(DoubleEliminationBuilder.letterLabel(26) == "Z")
        #expect(DoubleEliminationBuilder.letterLabel(27) == "AA")
        #expect(DoubleEliminationBuilder.letterLabel(52) == "ZZ")
        #expect(DoubleEliminationBuilder.letterLabel(53) == "AAA")
    }

    @Test func championshipGamesAreNumberedAndEliminationGamesAreLetteredIndependently() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 8)

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: [:], style: BracketStyle())

        // Then — Championship numbers from 1...
        #expect(brackets.winners.rounds[0].first?.matchLabel == "1")
        // ...while Elimination letters from A, on its own independent counter
        #expect(Set(brackets.losers.rounds[0].compactMap(\.matchLabel)) == ["A", "B"])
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

        // Then — the Championship final (game 1) is redrawn, then the grand final,
        // then the champion — no reset at all when the Championship champion wins
        // outright
        #expect(brackets.finals.rounds.count == 3)
        #expect(brackets.finals.rounds[0].first?.matchLabel == "1")
        #expect(brackets.finals.rounds[2].first?.competitor?.name == "A")
    }

    @Test func resetIsNotDrawnWhileTheGrandFinalIsUndecided() {
        // Given — only the semifinal is decided; the grand final itself is still open
        let field = [BracketCompetitor(name: "A", seed: 1), BracketCompetitor(name: "B", seed: 2)]
        let semiID = BracketMatchID(section: .winners, column: 0, index: 0)
        let results = [semiID: field[0].id]

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then — Championship final, grand final, and the (unknown) champion, no
        // reset slot at all
        #expect(brackets.finals.rounds.count == 3)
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

        // Then — Championship final, grand final, reset, and champion are all drawn,
        // the reset labeled one past the grand final, but the champion isn't known yet
        #expect(brackets.finals.rounds.count == 4)
        #expect(brackets.finals.rounds[2].first?.matchLabel == "3")
        #expect(brackets.finals.rounds[3].first?.competitor == nil)

        // When — A wins the reset
        results[resetID] = field[0].id
        brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then
        #expect(brackets.finals.rounds[3].first?.competitor?.name == "A")
    }

    @Test func championshipFinalIsRedrawnAlignedWithTheEliminationFinal() {
        // Given — only round 0 decided, so there's a real Elimination bracket but the
        // Championship final itself is still open
        let field = [
            BracketCompetitor(name: "A", seed: 1), BracketCompetitor(name: "B", seed: 2),
            BracketCompetitor(name: "C", seed: 3), BracketCompetitor(name: "D", seed: 4),
        ]
        let game0 = BracketMatchID(section: .winners, column: 0, index: 0)
        let game1 = BracketMatchID(section: .winners, column: 0, index: 1)
        let results: [BracketMatchID: UUID] = [game0: field[0].id, game1: field[2].id]

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then — column 0 is just the Elimination semifinal; column 1 holds the
        // Championship final (the Championship bracket's last game) directly above
        // the Elimination final, both indented to the same x position
        #expect(brackets.finals.rounds[0].count == 2)
        #expect(brackets.finals.rounds[1].count == 4)
        let championshipFinal = brackets.finals.rounds[1][0]
        let eliminationFinal = brackets.finals.rounds[1][2]
        #expect(championshipFinal.matchLabel == "3") // the Championship bracket's last game
        #expect(championshipFinal.frame.minX == eliminationFinal.frame.minX)
    }

    @Test func finalResultsReportsFirstThroughFourthPlaceForAFullyDecidedField() {
        // Given — A beats B, C beats D, then C beats A in the Championship final (A
        // drops to the Elimination bracket)
        let field = [
            BracketCompetitor(name: "A", seed: 1), BracketCompetitor(name: "B", seed: 2),
            BracketCompetitor(name: "C", seed: 3), BracketCompetitor(name: "D", seed: 4),
        ]
        let game0 = BracketMatchID(section: .winners, column: 0, index: 0)
        let game1 = BracketMatchID(section: .winners, column: 0, index: 1)
        let champFinal = BracketMatchID(section: .winners, column: 1, index: 0)
        let elimSemi = BracketMatchID(section: .losers, column: 0, index: 0)
        let elimFinal = BracketMatchID(section: .losers, column: 1, index: 0)
        let grandFinalID = BracketMatchID(section: .finals, column: 0, index: 0)
        let resetID = BracketMatchID(section: .finals, column: 1, index: 0)

        var results: [BracketMatchID: UUID] = [
            game0: field[0].id, game1: field[2].id, // A beats B, C beats D
            champFinal: field[2].id, // C beats A — A drops to the Elimination bracket
            elimSemi: field[1].id, // B (loser of game0) beats D (loser of game1)
            elimFinal: field[1].id, // B (the semifinal survivor) beats A
        ]
        // B (the Elimination champion) upsets C in the grand final, forcing a reset,
        // which C then wins
        results[grandFinalID] = field[1].id
        results[resetID] = field[2].id

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, style: BracketStyle())

        // Then
        let placements = brackets.finals.finalResults?.placements ?? []
        #expect(placements.map(\.place) == [1, 2, 3, 4])
        #expect(placements.map { $0.competitor?.name } == ["C", "B", "A", "D"])
        #expect(placements[0].sourceLabel == "W-5") // 1,2 = round 0; 3 = Championship final; 4 = grand final; 5 = reset
        #expect(placements[1].sourceLabel == "L-5")
        #expect(placements[2].sourceLabel == "L-B") // loser of the Elimination final
        #expect(placements[3].sourceLabel == "L-A") // loser of the Elimination semifinal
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

    // MARK: - Single elimination

    @Test func singleEliminationHasNoLosersBracketAtAll() {
        // Given / When
        let field = BracketDrawBuilder.makeField(count: 8)
        let brackets = DoubleEliminationBuilder.makeBrackets(
            field: field, results: [:], style: BracketStyle(), isDoubleElimination: false
        )

        // Then
        #expect(brackets.losers == .empty)
    }

    @Test func singleEliminationFinalsRedrawsTheSemifinalsAndTheFinal() {
        // Given — an 8-competitor field, fully decided
        let field = BracketDrawBuilder.makeField(count: 8)
        var results: [BracketMatchID: UUID] = [
            BracketMatchID(section: .winners, column: 0, index: 0): field[0].id,
            BracketMatchID(section: .winners, column: 0, index: 1): field[2].id,
            BracketMatchID(section: .winners, column: 0, index: 2): field[4].id,
            BracketMatchID(section: .winners, column: 0, index: 3): field[6].id,
            BracketMatchID(section: .winners, column: 1, index: 0): field[0].id,
            BracketMatchID(section: .winners, column: 1, index: 1): field[4].id,
        ]
        results[BracketMatchID(section: .winners, column: 2, index: 0)] = field[4].id

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(
            field: field, results: results, style: BracketStyle(), isDoubleElimination: false
        )

        // Then — two semifinal matches (four slots), the final (two slots), and the
        // champion — no grand final, no reset
        #expect(brackets.finals.rounds.map(\.count) == [4, 2, 1])
        #expect(brackets.finals.rounds[2].first?.competitor?.id == field[4].id)
    }

    @Test func singleEliminationFinalsHasJustTheFinalForATwoCompetitorField() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 2)
        let results = [BracketMatchID(section: .winners, column: 0, index: 0): field[0].id]

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(
            field: field, results: results, style: BracketStyle(), isDoubleElimination: false
        )

        // Then — just the one match and the champion, no semifinal row at all
        #expect(brackets.finals.rounds.map(\.count) == [2, 1])
    }

    @Test func singleEliminationFinalResultsReportsOnlyFirstAndSecondPlace() {
        // Given
        let field = BracketDrawBuilder.makeField(count: 2)
        let results = [BracketMatchID(section: .winners, column: 0, index: 0): field[0].id]

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(
            field: field, results: results, style: BracketStyle(), isDoubleElimination: false
        )

        // Then
        let placements = brackets.finals.finalResults?.placements ?? []
        #expect(placements.map(\.place) == [1, 2])
        #expect(placements.first?.competitor?.id == field[0].id)
    }

    // MARK: - Third/fourth place ranking

    @Test func thirdPlaceRankingControlsHowManyPlacementsAreReported() {
        // Given — A beats B, C beats D, then C beats A in the Championship final (A
        // drops to the Elimination bracket); B beats D, then B beats A
        let field = [
            BracketCompetitor(name: "A", seed: 1), BracketCompetitor(name: "B", seed: 2),
            BracketCompetitor(name: "C", seed: 3), BracketCompetitor(name: "D", seed: 4),
        ]
        let results: [BracketMatchID: UUID] = [
            BracketMatchID(section: .winners, column: 0, index: 0): field[0].id,
            BracketMatchID(section: .winners, column: 0, index: 1): field[2].id,
            BracketMatchID(section: .winners, column: 1, index: 0): field[2].id,
            BracketMatchID(section: .losers, column: 0, index: 0): field[1].id,
            BracketMatchID(section: .losers, column: 1, index: 0): field[1].id,
        ]

        // When / Then
        let none = DoubleEliminationBuilder.makeBrackets(
            field: field, results: results, style: BracketStyle(), thirdPlaceRanking: .none
        )
        #expect(none.finals.finalResults?.placements.map(\.place) == [1, 2])

        let thirdOnly = DoubleEliminationBuilder.makeBrackets(
            field: field, results: results, style: BracketStyle(), thirdPlaceRanking: .thirdOnly
        )
        #expect(thirdOnly.finals.finalResults?.placements.map(\.place) == [1, 2, 3])

        let thirdAndFourth = DoubleEliminationBuilder.makeBrackets(
            field: field, results: results, style: BracketStyle(), thirdPlaceRanking: .thirdAndFourth
        )
        #expect(thirdAndFourth.finals.finalResults?.placements.map(\.place) == [1, 2, 3, 4])
    }

    // MARK: - Scores

    @Test func scoreIsAppliedToTheWinnerAndLoserOfADecidedMatch() {
        // Given
        let field = [
            BracketCompetitor(name: "A", seed: 1), BracketCompetitor(name: "B", seed: 2),
            BracketCompetitor(name: "C", seed: 3), BracketCompetitor(name: "D", seed: 4),
        ]
        let matchID = BracketMatchID(section: .winners, column: 0, index: 0)

        // When — A beats B, 21-15
        let brackets = DoubleEliminationBuilder.makeBrackets(
            field: field, results: [matchID: field[0].id],
            scores: [matchID: BracketMatchScore(winnerScore: 21, loserScore: 15)],
            style: BracketStyle()
        )

        // Then
        #expect(brackets.winners.rounds[0][0].competitor?.name == "A")
        #expect(brackets.winners.rounds[0][0].competitor?.score == 21)
        #expect(brackets.winners.rounds[0][1].competitor?.name == "B")
        #expect(brackets.winners.rounds[0][1].competitor?.score == 15)

        // The next round's survivor is a fresh slot for a match that hasn't been
        // played yet — no score carries forward onto it.
        #expect(brackets.winners.rounds[1][0].competitor?.score == nil)
    }

    @Test func reDecidingAnUpstreamMatchPrunesItsDownstreamScoreToo() {
        // Given — P1 beats P2, P3 beats P4, then P1 beats P3 in the final, all scored
        let field = [
            BracketCompetitor(name: "P1", seed: 1), BracketCompetitor(name: "P2", seed: 2),
            BracketCompetitor(name: "P3", seed: 3), BracketCompetitor(name: "P4", seed: 4),
        ]
        let matchZero = BracketMatchID(section: .winners, column: 0, index: 0)
        let matchOne = BracketMatchID(section: .winners, column: 0, index: 1)
        let finalMatch = BracketMatchID(section: .winners, column: 1, index: 0)
        var results = [matchZero: field[0].id, matchOne: field[2].id, finalMatch: field[0].id]
        var scores: [BracketMatchID: BracketMatchScore] = [
            matchZero: BracketMatchScore(winnerScore: 10, loserScore: 5),
            matchOne: BracketMatchScore(winnerScore: 10, loserScore: 5),
            finalMatch: BracketMatchScore(winnerScore: 10, loserScore: 5),
        ]

        // When — the round-0 match is re-decided the other way, so the final's
        // stored winner (P1) is no longer one of its actual entrants (P2 vs P3)
        results[matchZero] = field[1].id
        scores[matchZero] = BracketMatchScore(winnerScore: 12, loserScore: 8)
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, scores: scores, style: BracketStyle())

        // Then
        #expect(brackets.appliedScores[matchZero] == BracketMatchScore(winnerScore: 12, loserScore: 8))
        #expect(brackets.appliedScores[matchOne] == BracketMatchScore(winnerScore: 10, loserScore: 5))
        #expect(brackets.appliedScores[finalMatch] == nil)
    }

    @Test func scoreIsAppliedToTheGrandFinal() {
        // Given — a 2-competitor field: A beats B 11-9, then A wins the grand final 15-13
        let field = [BracketCompetitor(name: "A", seed: 1), BracketCompetitor(name: "B", seed: 2)]
        let semiID = BracketMatchID(section: .winners, column: 0, index: 0)
        let grandFinalID = BracketMatchID(section: .finals, column: 0, index: 0)
        let results = [semiID: field[0].id, grandFinalID: field[0].id]
        let scores: [BracketMatchID: BracketMatchScore] = [
            semiID: BracketMatchScore(winnerScore: 11, loserScore: 9),
            grandFinalID: BracketMatchScore(winnerScore: 15, loserScore: 13),
        ]

        // When
        let brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, scores: scores, style: BracketStyle())

        // Then — the Championship final (redrawn in the Finals bracket) keeps its own
        // score, and the grand final gets its own
        #expect(brackets.finals.rounds[0][0].competitor?.score == 11)
        #expect(brackets.finals.rounds[0][1].competitor?.score == 9)
        #expect(brackets.finals.rounds[1][0].competitor?.score == 15)
        #expect(brackets.finals.rounds[1][1].competitor?.score == 13)
    }

    @Test func undoingAWinnersBracketMatchClearsEveryEliminationMatchItsLoserWentOnToPlay() {
        // Given — an 8-field: field[0] beats field[1] (game 0); field[1] (the loser)
        // then wins two more rounds in the Elimination bracket, each scored
        let field = BracketDrawBuilder.makeField(count: 8)
        let game0 = BracketMatchID(section: .winners, column: 0, index: 0) // field[0] vs field[1]
        let game1 = BracketMatchID(section: .winners, column: 0, index: 1) // field[2] vs field[3]
        let game2 = BracketMatchID(section: .winners, column: 0, index: 2) // field[4] vs field[5]
        let game3 = BracketMatchID(section: .winners, column: 0, index: 3) // field[6] vs field[7]
        let semiA = BracketMatchID(section: .winners, column: 1, index: 0) // field[0] vs field[2]
        let semiB = BracketMatchID(section: .winners, column: 1, index: 1) // field[4] vs field[6]
        let elimCol0Match0 = BracketMatchID(section: .losers, column: 0, index: 0) // field[1] vs field[3]
        let elimCol1Match0 = BracketMatchID(section: .losers, column: 1, index: 0) // field[6] (drop-in) vs field[1]

        var results: [BracketMatchID: UUID] = [
            game0: field[0].id, game1: field[2].id, game2: field[4].id, game3: field[6].id,
            semiA: field[0].id, semiB: field[4].id,
            elimCol0Match0: field[1].id, // field[1] beats field[3]
            elimCol1Match0: field[1].id, // field[1] beats the drop-in (field[6])
        ]
        var scores: [BracketMatchID: BracketMatchScore] = [
            game0: BracketMatchScore(winnerScore: 10, loserScore: 5),
            elimCol0Match0: BracketMatchScore(winnerScore: 8, loserScore: 4),
            elimCol1Match0: BracketMatchScore(winnerScore: 9, loserScore: 7),
        ]

        // Sanity check — field[1]'s whole Elimination run is recorded before we undo
        var brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, scores: scores, style: BracketStyle())
        #expect(brackets.losers.rounds[0][0].competitor?.score == 8)
        #expect(brackets.losers.rounds[1][1].competitor?.score == 9)

        // When — undo the very first game (field[0] vs field[1])
        results.removeValue(forKey: game0)
        scores.removeValue(forKey: game0)
        brackets = DoubleEliminationBuilder.makeBrackets(field: field, results: results, scores: scores, style: BracketStyle())

        // Then — field[1] (the loser who dropped to Elimination) has no competitor or
        // score left in either Elimination match it went on to play...
        #expect(brackets.losers.rounds[0][0].competitor == nil)
        #expect(brackets.appliedScores[elimCol0Match0] == nil)
        #expect(brackets.appliedScores[elimCol1Match0] == nil)
        // ...and field[0] (the winner who advanced) is equally gone from the
        // semifinal it went on to play, on the Championship side
        #expect(brackets.winners.rounds[1][0].competitor == nil)
        #expect(brackets.appliedResults[semiA] == nil)
    }
}
