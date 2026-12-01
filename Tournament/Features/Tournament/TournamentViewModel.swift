//
//  TournamentViewModel.swift
//  Casual Tournament
//

import Observation

@Observable
@MainActor
final class TournamentViewModel {

    let tournament: Tournament
    var alertMessage: String?

    private let tournamentService: TournamentServiceProtocol
    private let persistenceService: PersistenceServiceProtocol

    init(tournament: Tournament, tournamentService: TournamentServiceProtocol, persistenceService: PersistenceServiceProtocol) {
        self.tournament = tournament
        self.tournamentService = tournamentService
        self.persistenceService = persistenceService
    }

    var hasEnded: Bool {
        tournamentService.hasEnded(tournament)
    }

    func teamTapped(_ team: Team, in game: Game) {
        guard hasEnded == false else {
            alertMessage = "\(tournament.name) has already ended.\nNo changes allowed."
            return
        }
        guard let topTeam = game.topTeam, let bottomTeam = game.bottomTeam,
              topTeam.isBye == false, bottomTeam.isBye == false else { return }
        tournamentService.recordResult(winner: team, in: game, tournament: tournament)
        persistenceService.save()
    }

    /// "Loser of N" for slots fed by another game's loser — derived on demand rather
    /// than stored, since any game's wiring already tells us where losers go.
    func placeholder(for game: Game, top: Bool) -> String? {
        guard let source = tournament.games.first(where: {
            $0.loserGame?.number == game.number && $0.loserToTop == top
        }) else {
            return nil
        }
        return "Loser of \(source.number)"
    }

    func game(number: Int) -> Game? {
        tournament.games.first { $0.number == number }
    }

    func isByeGame(number: Int) -> Bool {
        guard let game = game(number: number) else { return false }
        return game.topTeam?.isBye == true || game.bottomTeam?.isBye == true
    }
}
