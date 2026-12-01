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
    func createTournament(name: String, location: String, date: Date, teams: [TeamInput]) -> Tournament
    func recordResult(winner: Team, in game: Game, tournament: Tournament)
    func hasEnded(_ tournament: Tournament) -> Bool
}

@MainActor
final class LiveTournamentService: TournamentServiceProtocol {

    // MARK: - Tournament creation

    func createTournament(name: String, location: String, date: Date, teams: [TeamInput]) -> Tournament {
        let tournament = Tournament(name: name, location: location, date: date)

        let bracketSize = BracketConfiguration.bracketSize(forTeamCount: teams.count)
        let seeds = BracketConfiguration.seeds(forBracketSize: bracketSize)
        let advancements = BracketConfiguration.advancements[bracketSize]!

        var paddedTeams = teams.enumerated().map { index, input in
            Team(name: input.name, orderIndex: index, topColorHex: input.topColorHex, bottomColorHex: input.bottomColorHex)
        }
        while paddedTeams.count < bracketSize {
            paddedTeams.append(Team(name: "bye", orderIndex: paddedTeams.count))
        }
        let seededTeams = seeds.map { paddedTeams[$0 - 1] }
        tournament.teams = seededTeams

        let games = advancements.enumerated().map { index, advancement in
            Game(
                number: index + 1,
                winnerToTop: advancement.winnerDestination?.isTop ?? false,
                loserToTop: advancement.loserDestination?.isTop ?? false
            )
        }
        for (index, advancement) in advancements.enumerated() {
            games[index].winnerGameNumber = advancement.winnerDestination?.gameNumber
            games[index].loserGameNumber = advancement.loserDestination?.gameNumber
        }
        tournament.games = games
        for g in 0..<(bracketSize / 2) {
            games[g].setTeam(seededTeams[2 * g], top: true)
            games[g].setTeam(seededTeams[2 * g + 1], top: false)
        }

        // Byes play themselves out immediately, which can cascade into further byes.
        for g in 0..<(bracketSize / 2) {
            autoAdvanceIfBye(games[g])
        }

        return tournament
    }

    // MARK: - Recording results

    func recordResult(winner: Team, in game: Game, tournament: Tournament) {
        let bracketSize = tournament.bracketSize
        if game.number == bracketSize {
            recordGrandFinalResult(winner: winner, game: game, tournament: tournament)
        } else if game.number == 2 * bracketSize - 1 {
            recordBracketResetResult(winner: winner, game: game, tournament: tournament)
        } else {
            recordWinner(winner, in: game)
        }
    }

    func hasEnded(_ tournament: Tournament) -> Bool {
        tournament.winner != nil
    }

    // MARK: - Grand final / bracket reset

    /// Game number == bracketSize: the upper-bracket champion vs. the lower-bracket champion.
    /// If the upper-bracket champion (top) wins, the tournament is over. If the lower-bracket
    /// champion (bottom) wins, a bracket-reset decider is forced (handled generically via
    /// `recordWinner`, which feeds the reset game through the normal winner/loser wiring).
    private func recordGrandFinalResult(winner: Team, game: Game, tournament: Tournament) {
        guard let topTeam = game.topTeam, let bottomTeam = game.bottomTeam else { return }
        if winner == topTeam {
            game.winner = winner
            game.winnerGame?.setTeam(winner, top: true)
            let loserFinal = loserFinalGame(for: tournament)
            let third = loserFinal.flatMap { $0.topTeam == bottomTeam ? $0.bottomTeam : $0.topTeam }
            tournament.winner = winner
            tournament.second = bottomTeam
            tournament.third = third
        } else {
            recordWinner(winner, in: game)
        }
    }

    /// Game number == 2 * bracketSize - 1: the "if necessary" decider, only reached when the
    /// lower-bracket champion won the grand final once already. Whoever wins here wins it all.
    private func recordBracketResetResult(winner: Team, game: Game, tournament: Tournament) {
        guard let topTeam = game.topTeam, let bottomTeam = game.bottomTeam else { return }
        game.winner = winner
        let runnerUp = winner == topTeam ? bottomTeam : topTeam
        let loserFinal = loserFinalGame(for: tournament)
        let third = loserFinal.flatMap { $0.bottomTeam == bottomTeam ? $0.topTeam : $0.bottomTeam }
        tournament.winner = winner
        tournament.second = runnerUp
        tournament.third = third
    }

    private func loserFinalGame(for tournament: Tournament) -> Game? {
        let loserFinalNumber = 2 * tournament.bracketSize - 2
        return tournament.games.first { $0.number == loserFinalNumber }
    }

    // MARK: - Standard result propagation

    private func recordWinner(_ winner: Team, in game: Game) {
        guard let topTeam = game.topTeam, let bottomTeam = game.bottomTeam else { return }
        let loser = winner == topTeam ? bottomTeam : topTeam
        if game.winner != nil {
            clearForward(from: game)
        }
        applyResult(winner: winner, loser: loser, game: game)
    }

    /// Wipes previously-applied downstream results when a game's outcome is changed.
    private func clearForward(from game: Game) {
        var queue: [(game: Game, toTop: Bool)] = []
        if let winnerGame = game.winnerGame { queue.append((winnerGame, game.winnerToTop)) }
        if let loserGame = game.loserGame { queue.append((loserGame, game.loserToTop)) }

        while !queue.isEmpty {
            let (target, toTop) = queue.removeFirst()
            if target.winner != nil {
                if let winnerGame = target.winnerGame { queue.append((winnerGame, target.winnerToTop)) }
                if let loserGame = target.loserGame { queue.append((loserGame, target.loserToTop)) }
            }
            target.setTeam(nil, top: toTop)
            target.winner = nil
        }
    }

    private func applyResult(winner: Team, loser: Team, game: Game) {
        game.winner = winner
        if let winnerGame = game.winnerGame {
            winnerGame.setTeam(winner, top: game.winnerToTop)
            autoAdvanceIfBye(winnerGame)
        }
        if let loserGame = game.loserGame {
            loserGame.setTeam(loser, top: game.loserToTop)
            autoAdvanceIfBye(loserGame)
        }
    }

    private func autoAdvanceIfBye(_ game: Game) {
        guard let top = game.topTeam, let bottom = game.bottomTeam else { return }
        if top.isBye {
            applyResult(winner: bottom, loser: top, game: game)
        } else if bottom.isBye {
            applyResult(winner: top, loser: bottom, game: game)
        }
    }
}
