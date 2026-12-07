//
//  TournamentServiceTests.swift
//  CasualTournamentTests
//

import Foundation
import Testing
@testable import Casual_Tournament

@MainActor
struct TournamentServiceTests {

    // MARK: - Helpers

    private let sut = LiveTournamentService()

    private func teamInputs(named names: [String]) -> [TeamInput] {
        names.map { TeamInput(name: $0, topColorHex: "000000", bottomColorHex: "FFFFFF") }
    }

    private func makeTournament(
        named names: [String] = ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"],
        isDoubleElimination: Bool = true,
        thirdPlaceRanking: ThirdPlaceRanking = .thirdAndFourth
    ) -> Tournament {
        sut.createTournament(
            name: "Test Cup", location: "Gym", date: .now, teams: teamInputs(named: names),
            isDoubleElimination: isDoubleElimination, thirdPlaceRanking: thirdPlaceRanking
        )
    }

    private func team(_ name: String, in tournament: Tournament) -> Team {
        tournament.teams.first { $0.name == name }!
    }

    private func matchID(_ section: BracketSection, _ column: Int, _ index: Int) -> BracketMatchID {
        BracketMatchID(section: section, column: column, index: index)
    }

    // MARK: - Creation / seeding

    @Test func eightTeamsSeedIntoStandardFirstRoundPairings() {
        // Given / When
        let tournament = makeTournament(named: ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"])
        let brackets = sut.brackets(for: tournament, style: BracketStyle())

        // Then — standard 8-team seeding: 1v8, 5v4, 3v6, 7v2
        #expect(tournament.bracketSize == 8)
        #expect(brackets.winners.rounds[0].map { $0.competitor?.name } == [
            "T1", "T8", "T5", "T4", "T3", "T6", "T7", "T2",
        ])
    }

    @Test func fewerThanBracketSizeTeamsArePaddedWithByes() {
        // Given / When
        let tournament = makeTournament(named: ["T1", "T2", "T3", "T4", "T5"])

        // Then
        #expect(tournament.bracketSize == 8)
        #expect(tournament.teams.filter(\.isBye).count == 3)
    }

    @Test func byeGamesAutoResolveWhenBuildingBrackets() {
        // Given — 5 real teams seeded against 3 byes
        let tournament = makeTournament(named: ["T1", "T2", "T3", "T4", "T5"])

        // When
        let brackets = sut.brackets(for: tournament, style: BracketStyle())

        // Then — any round-0 match pairing a real team against a bye auto-resolves
        // with no result needing to be recorded
        let round0 = brackets.winners.rounds[0]
        for pairIndex in stride(from: 0, to: round0.count, by: 2) {
            let top = round0[pairIndex]
            let bottom = round0[pairIndex + 1]
            if top.competitor?.isBye == true || bottom.competitor?.isBye == true {
                #expect(top.outcome != .undecided || bottom.outcome != .undecided)
            }
        }
    }

    // MARK: - Recording / undoing results

    @Test func recordingAWinPersistsAndIsReflectedImmediately() {
        // Given
        let tournament = makeTournament()
        let t1 = team("T1", in: tournament)
        let game0 = matchID(.winners, 0, 0)

        // When
        sut.recordWin(matchID: game0, winner: t1, winnerScore: 21, loserScore: 15, in: tournament)

        // Then
        let brackets = sut.brackets(for: tournament, style: BracketStyle())
        #expect(brackets.winners.rounds[0][0].outcome == .won)
        #expect(brackets.winners.rounds[0][0].competitor?.score == 21)
        #expect(tournament.games.count == 1)
    }

    @Test func undoingAWinClearsItAndEverythingDownstream() {
        // Given — T1 beats T8 and T5 beats T4 (both round-0 games feeding the
        // semifinal), then T1 beats T5 in the semifinal too
        let tournament = makeTournament()
        let game0 = matchID(.winners, 0, 0) // T1 vs T8
        let game1 = matchID(.winners, 0, 1) // T5 vs T4
        let semi = matchID(.winners, 1, 0) // winner of game0 vs winner of game1
        sut.recordWin(matchID: game0, winner: team("T1", in: tournament), winnerScore: 2, loserScore: 0, in: tournament)
        sut.recordWin(matchID: game1, winner: team("T5", in: tournament), winnerScore: 2, loserScore: 0, in: tournament)
        sut.recordWin(matchID: semi, winner: team("T1", in: tournament), winnerScore: 3, loserScore: 1, in: tournament)
        #expect(sut.brackets(for: tournament, style: BracketStyle()).winners.rounds[1][0].competitor?.score == 3)

        // When — undo the very first game
        sut.undoResult(game0, in: tournament)

        // Then — the semifinal (which depended on game0's winner) reverts too
        let after = sut.brackets(for: tournament, style: BracketStyle())
        #expect(after.winners.rounds[0][0].outcome == .undecided)
        #expect(after.winners.rounds[1][0].competitor == nil)
        #expect(after.appliedResults[semi] == nil)
    }

    /// Decides every remaining match in `section` by always picking the top slot's
    /// competitor as the winner — enough to drive a bracket to its champion without
    /// hand-tracing its (possibly cross-seeded) wiring.
    private func autoPlay(_ section: BracketSection, in tournament: Tournament) {
        while true {
            let brackets = sut.brackets(for: tournament, style: BracketStyle())
            let layout: BracketLayout
            switch section {
            case .winners: layout = brackets.winners
            case .losers: layout = brackets.losers
            case .finals: layout = brackets.finals
            }
            guard let match = layout.rounds.flatMap({ $0 }).first(where: {
                $0.matchID != nil && $0.outcome == .undecided && $0.competitor?.isBye == false
            }) else { break }
            let matchID = match.matchID!
            let slots = layout.rounds.flatMap { $0 }.filter { $0.matchID == matchID }
            guard slots.count == 2,
                  let opponent = slots.first(where: { $0.competitor?.id != match.competitor?.id })?.competitor,
                  opponent.isBye == false,
                  let winnerTeam = tournament.teams.first(where: { $0.competitorID == match.competitor?.id })
            else { break }
            sut.recordWin(matchID: matchID, winner: winnerTeam, winnerScore: 2, loserScore: 1, in: tournament)
        }
    }

    @Test func hasEndedReflectsWhetherATournamentWinnerIsSet() {
        // Given
        let tournament = makeTournament()

        // Then
        #expect(sut.hasEnded(tournament) == false)
        tournament.winner = team("T1", in: tournament)
        #expect(sut.hasEnded(tournament) == true)
    }

    // MARK: - Grand final / final placements

    /// Plays the Championship bracket through to the grand final with no upsets.
    private func playToGrandFinal(_ tournament: Tournament) {
        func win(_ name: String, _ opponent: String, _ matchID: BracketMatchID) {
            sut.recordWin(matchID: matchID, winner: team(name, in: tournament), winnerScore: 2, loserScore: 1, in: tournament)
        }
        win("T1", "T8", matchID(.winners, 0, 0))
        win("T5", "T4", matchID(.winners, 0, 1))
        win("T3", "T6", matchID(.winners, 0, 2))
        win("T7", "T2", matchID(.winners, 0, 3))
        win("T1", "T5", matchID(.winners, 1, 0))
        win("T3", "T7", matchID(.winners, 1, 1))
        win("T1", "T3", matchID(.winners, 2, 0))
    }

    @Test func championshipChampionWinningGrandFinalEndsTheTournamentOutright() {
        // Given — the grand final needs both bracket champions decided before it can
        // be decided itself, so the Elimination bracket has to be fully played too
        let tournament = makeTournament()
        playToGrandFinal(tournament)
        autoPlay(.losers, in: tournament)
        let grandFinalID = BracketMatchID(section: .finals, column: 0, index: 0)

        // When
        sut.recordWin(matchID: grandFinalID, winner: team("T1", in: tournament), winnerScore: 3, loserScore: 2, in: tournament)

        // Then
        #expect(tournament.winner?.name == "T1")
        #expect(sut.hasEnded(tournament) == true)
    }

    @Test func eliminationChampionWinningGrandFinalForcesAResetGame() {
        // Given — play the Championship bracket to the grand final, then fully play
        // out the Elimination bracket (always picking the top slot) to get its champion
        let tournament = makeTournament()
        playToGrandFinal(tournament)
        autoPlay(.losers, in: tournament)
        let eliminationChampionID = sut.brackets(for: tournament, style: BracketStyle()).losers.rounds.last?.first?.competitor?.id
        let eliminationChampionTeam = tournament.teams.first { $0.competitorID == eliminationChampionID }!
        let grandFinalID = BracketMatchID(section: .finals, column: 0, index: 0)

        // When — the Elimination champion upsets the grand final
        sut.recordWin(matchID: grandFinalID, winner: eliminationChampionTeam, winnerScore: 3, loserScore: 2, in: tournament)

        // Then — not over yet; a reset is now drawn
        #expect(sut.hasEnded(tournament) == false)
        let resetID = BracketMatchID(section: .finals, column: 1, index: 0)
        let afterUpset = sut.brackets(for: tournament, style: BracketStyle())
        #expect(afterUpset.finals.rounds.contains { $0.contains { $0.matchID == resetID } })

        // When — T1 (the Championship champion) wins the reset
        sut.recordWin(matchID: resetID, winner: team("T1", in: tournament), winnerScore: 2, loserScore: 1, in: tournament)

        // Then
        #expect(tournament.winner?.name == "T1")
        #expect(tournament.second?.name == eliminationChampionTeam.name)
    }
}
