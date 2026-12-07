//
//  TournamentViewModel.swift
//  Casual Tournament
//

import Observation

/// Drives a persisted tournament's bracket screen — a thin, persistence-backed sibling
/// of `BracketDrawViewModel`. `brackets` is rebuilt from the `Tournament`'s teams and
/// recorded games via `TournamentServiceProtocol.brackets(for:style:)` after every
/// change, the same pure-rebuild approach the in-memory demo uses.
@Observable
@MainActor
final class TournamentViewModel: BracketInteracting {

    let tournament: Tournament
    var selectedSection: BracketSection = .winners
    var alertMessage: String?

    let style = BracketStyle()
    private(set) var brackets: DoubleEliminationBrackets

    private let tournamentService: TournamentServiceProtocol
    private let persistenceService: PersistenceServiceProtocol

    init(tournament: Tournament, tournamentService: TournamentServiceProtocol, persistenceService: PersistenceServiceProtocol) {
        self.tournament = tournament
        self.tournamentService = tournamentService
        self.persistenceService = persistenceService
        brackets = tournamentService.brackets(for: tournament, style: style)
    }

    var layout: BracketLayout {
        switch selectedSection {
        case .winners: brackets.winners
        case .losers: brackets.losers
        case .finals: brackets.finals
        }
    }

    var hasEnded: Bool {
        tournamentService.hasEnded(tournament)
    }

    // MARK: - Intent methods

    /// See `BracketDrawViewModel.matchInfo(for:)` — identical eligibility logic, plus
    /// a guard against tapping after the tournament has already ended.
    func matchInfo(for node: BracketSlotNode) -> BracketSlotMatchInfo? {
        guard hasEnded == false else {
            alertMessage = "\(tournament.name) has already ended.\nNo changes allowed."
            return nil
        }
        guard let matchID = node.matchID, let competitor = node.competitor, competitor.isBye == false else { return nil }

        let matchSlots = layout(for: matchID.section).rounds.flatMap { $0 }.filter { $0.matchID == matchID }
        guard matchSlots.count == 2,
              let opponent = matchSlots.first(where: { $0.competitor?.id != competitor.id })?.competitor,
              opponent.isBye == false else { return nil }

        let hasExistingResult = tournament.games.contains { $0.matchID == matchID }
        return BracketSlotMatchInfo(matchID: matchID, competitor: competitor, opponent: opponent, hasExistingResult: hasExistingResult)
    }

    func undoResult(_ matchID: BracketMatchID) {
        tournamentService.undoResult(matchID, in: tournament)
        persistenceService.save()
        rebuildBrackets()
    }

    func recordWin(matchID: BracketMatchID, winner: BracketCompetitor, winnerScore: Int?, loserScore: Int?) {
        guard let winnerTeam = tournament.team(withCompetitorID: winner.id) else { return }
        tournamentService.recordWin(matchID: matchID, winner: winnerTeam, winnerScore: winnerScore, loserScore: loserScore, in: tournament)
        persistenceService.save()
        rebuildBrackets()
    }

    // MARK: - Private

    private func layout(for section: BracketSection) -> BracketLayout {
        switch section {
        case .winners: brackets.winners
        case .losers: brackets.losers
        case .finals: brackets.finals
        }
    }

    private func rebuildBrackets() {
        brackets = tournamentService.brackets(for: tournament, style: style)
    }
}
