//
//  CreateTournamentViewModel.swift
//  Casual Tournament
//

import Foundation
import Observation

@Observable
@MainActor
final class CreateTournamentViewModel {

    static let teamCountRange = 4...64

    var tournamentName = ""
    var location = ""
    var date = Date.now
    var isDoubleElimination = true
    var thirdPlaceRanking: ThirdPlaceRanking = .thirdAndFourth
    private(set) var teams: [TeamDraft] = []
    var errorMessage: String?

    private let tournamentService: TournamentServiceProtocol
    private let persistenceService: PersistenceServiceProtocol
    private let onTournamentCreated: (Tournament) -> Void
    private var colorPool: [TeamColorGradient]

    init(
        tournamentService: TournamentServiceProtocol,
        persistenceService: PersistenceServiceProtocol,
        onTournamentCreated: @escaping (Tournament) -> Void
    ) {
        self.tournamentService = tournamentService
        self.persistenceService = persistenceService
        self.onTournamentCreated = onTournamentCreated
        self.colorPool = TeamColorPalette.gradients.shuffled()
        self.teams = []
        for n in 1...7 {
            let gradient = nextColor()
            teams.append(TeamDraft(name: "Team \(n)", topColorHex: gradient.topHex, bottomColorHex: gradient.bottomHex))
        }
    }

    // MARK: - Intent methods

    func addTeamTapped(named name: String) {
        let gradient = nextColor()
        teams.append(TeamDraft(name: name, topColorHex: gradient.topHex, bottomColorHex: gradient.bottomHex))
    }

    func renameTeam(_ team: TeamDraft, to newName: String) {
        guard newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else { return }
        guard let index = teams.firstIndex(where: { $0.id == team.id }) else { return }
        teams[index].name = newName
    }

    func deleteTeam(_ team: TeamDraft) {
        teams.removeAll { $0.id == team.id }
    }

    func moveTeams(fromOffsets source: IndexSet, toOffset destination: Int) {
        teams.move(fromOffsets: source, toOffset: destination)
    }

    func beginTournamentTapped() {
        let trimmedName = tournamentName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedName.isEmpty == false else {
            errorMessage = "Please enter a name for your tournament."
            return
        }
        guard Self.teamCountRange.contains(teams.count) else {
            errorMessage = "Tournaments must have at least \(Self.teamCountRange.lowerBound) teams "
                + "and at most \(Self.teamCountRange.upperBound)."
            return
        }

        let teamInputs = teams.map { TeamInput(name: $0.name, topColorHex: $0.topColorHex, bottomColorHex: $0.bottomColorHex) }
        let tournament = tournamentService.createTournament(
            name: trimmedName, location: location, date: date, teams: teamInputs,
            isDoubleElimination: isDoubleElimination, thirdPlaceRanking: thirdPlaceRanking
        )
        persistenceService.insert(tournament)
        persistenceService.save()
        onTournamentCreated(tournament)
    }

    // MARK: - Private

    private func nextColor() -> TeamColorGradient {
        guard colorPool.isEmpty == false else {
            return TeamColorGradient(topHex: "32ACF7", bottomHex: "055188") // ltBlue/dkBlue fallback
        }
        return colorPool.removeFirst()
    }
}
