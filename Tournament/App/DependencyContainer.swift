//
//  DependencyContainer.swift
//  Casual Tournament
//

import SwiftData

@MainActor
final class DependencyContainer {

    let modelContainer: ModelContainer
    let persistenceService: PersistenceServiceProtocol
    let tournamentService: TournamentServiceProtocol

    init() {
        let modelContainer = try! ModelContainer(for: Tournament.self, Team.self, Game.self)
        self.modelContainer = modelContainer
        self.persistenceService = PersistenceService(modelContainer: modelContainer)
        self.tournamentService = LiveTournamentService()
    }
}
