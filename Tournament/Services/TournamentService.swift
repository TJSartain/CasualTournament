//
//  TournamentService.swift
//  Casual Tournament
//

import Foundation

/// A team as entered on the Create Tournament screen — already named and colored
/// before the tournament (and its SwiftData objects) exist.
struct TeamInput: Sendable {
    let name: String
    let topColorHex: String
    let bottomColorHex: String
}

@MainActor
protocol TournamentServiceProtocol {
    func createTournament(
        name: String, location: String, date: Date, teams: [TeamInput],
        isDoubleElimination: Bool, thirdPlaceRanking: ThirdPlaceRanking
    ) -> Tournament
    func brackets(for tournament: Tournament, style: BracketStyle) -> DoubleEliminationBrackets
    func recordWin(matchID: BracketMatchID, winner: Team, winnerScore: Int?, loserScore: Int?, in tournament: Tournament)
    func undoResult(_ matchID: BracketMatchID, in tournament: Tournament)
    func hasEnded(_ tournament: Tournament) -> Bool
}

/// Persists only the raw inputs `DoubleEliminationBuilder.makeBrackets` already takes
/// — the seeded field, the format options, and the set of decided matches (winner +
/// score) — and re-derives the entire visual bracket on every call to `brackets(for:)`
/// by calling that same pure, already-tested function. There's no precomputed
/// advancement graph to maintain: undoing a result is just deleting its one `Game`
/// row and letting the rebuild naturally drop everything downstream that depended on
/// it, exactly like `BracketDrawViewModel.undoResult` already does for the in-memory
/// Bracket Draw demo.
@MainActor
final class LiveTournamentService: TournamentServiceProtocol {

    // MARK: - Tournament creation

    func createTournament(
        name: String, location: String, date: Date, teams: [TeamInput],
        isDoubleElimination: Bool, thirdPlaceRanking: ThirdPlaceRanking
    ) -> Tournament {
        let tournament = Tournament(name: name, location: location, date: date)
        tournament.isDoubleElimination = isDoubleElimination
        tournament.thirdPlaceRanking = thirdPlaceRanking

        let bracketSize = BracketConfiguration.bracketSize(forTeamCount: teams.count)

        // `orderIndex` is each team's 0-based seed rank — stable, and independent of
        // whatever order SwiftData hands the `teams` relationship back in later.
        var seededTeams = teams.enumerated().map { index, input in
            Team(name: input.name, orderIndex: index, topColorHex: input.topColorHex, bottomColorHex: input.bottomColorHex)
        }
        while seededTeams.count < bracketSize {
            seededTeams.append(Team(name: "bye", orderIndex: seededTeams.count))
        }
        tournament.teams = seededTeams

        return tournament
    }

    // MARK: - Reading the bracket

    func brackets(for tournament: Tournament, style: BracketStyle) -> DoubleEliminationBrackets {
        let field = bracketPositionField(for: tournament)
        let (results, scores) = resultsAndScores(for: tournament)
        return DoubleEliminationBuilder.makeBrackets(
            field: field, results: results, scores: scores, style: style,
            isDoubleElimination: tournament.isDoubleElimination, thirdPlaceRanking: tournament.thirdPlaceRanking
        )
    }

    func hasEnded(_ tournament: Tournament) -> Bool {
        tournament.winner != nil
    }

    // MARK: - Recording results

    func recordWin(matchID: BracketMatchID, winner: Team, winnerScore: Int?, loserScore: Int?, in tournament: Tournament) {
        tournament.games.removeAll { $0.matchID == matchID }
        let number = (tournament.games.map(\.number).max() ?? 0) + 1
        let game = Game(
            number: number, matchID: matchID, winnerCompetitorID: winner.competitorID,
            winnerScore: winnerScore, loserScore: loserScore
        )
        tournament.games.append(game)
        updateFinalPlacements(for: tournament)
    }

    func undoResult(_ matchID: BracketMatchID, in tournament: Tournament) {
        tournament.games.removeAll { $0.matchID == matchID }
        updateFinalPlacements(for: tournament)
    }

    // MARK: - Private

    /// `tournament.teams` in bracket-position order (field[0] vs field[1], and so
    /// on) — re-derived from each team's stable `orderIndex` (its seed rank) via the
    /// same seeding table creation used, rather than trusting the relationship
    /// array's own order, which SwiftData doesn't guarantee stays stable across fetches.
    private func bracketPositionField(for tournament: Tournament) -> [BracketCompetitor] {
        let seedOrder = BracketConfiguration.seeds(forBracketSize: tournament.bracketSize)
        let bySeedRank = Dictionary(uniqueKeysWithValues: tournament.teams.map { ($0.orderIndex, $0) })
        return seedOrder.map { seed in
            let team = bySeedRank[seed - 1]!
            return BracketCompetitor(
                id: team.competitorID, name: team.isBye ? "Bye" : team.name, seed: seed, isBye: team.isBye
            )
        }
    }

    private func resultsAndScores(
        for tournament: Tournament
    ) -> (results: [BracketMatchID: UUID], scores: [BracketMatchID: BracketMatchScore]) {
        var results: [BracketMatchID: UUID] = [:]
        var scores: [BracketMatchID: BracketMatchScore] = [:]
        for game in tournament.games {
            guard let matchID = game.matchID, let winnerID = game.winnerCompetitorID else { continue }
            results[matchID] = winnerID
            if let winnerScore = game.winnerScore, let loserScore = game.loserScore {
                scores[matchID] = BracketMatchScore(winnerScore: winnerScore, loserScore: loserScore)
            }
        }
        return (results, scores)
    }

    private func updateFinalPlacements(for tournament: Tournament) {
        let placements = brackets(for: tournament, style: BracketStyle()).finals.finalResults?.placements ?? []
        func team(forPlace place: Int) -> Team? {
            guard let id = placements.first(where: { $0.place == place })?.competitor?.id else { return nil }
            return tournament.team(withCompetitorID: id)
        }
        tournament.winner = team(forPlace: 1)
        tournament.second = team(forPlace: 2)
        tournament.third = team(forPlace: 3)
        tournament.fourth = team(forPlace: 4)
    }
}
