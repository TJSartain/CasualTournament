//
//  HistoryViewModel.swift
//  Casual Tournament
//

import Observation

@Observable
@MainActor
final class HistoryViewModel {

    private(set) var tournaments: [Tournament] = []

    private let persistenceService: PersistenceServiceProtocol

    init(persistenceService: PersistenceServiceProtocol) {
        self.persistenceService = persistenceService
    }

    func onAppear() {
        tournaments = persistenceService.fetchTournaments()
    }

    func deleteTournament(_ tournament: Tournament) {
        persistenceService.delete(tournament)
        persistenceService.save()
        tournaments = persistenceService.fetchTournaments()
    }
}
