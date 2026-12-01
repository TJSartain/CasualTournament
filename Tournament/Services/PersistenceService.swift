//
//  PersistenceService.swift
//  Casual Tournament
//

import Foundation
import SwiftData

@MainActor
protocol PersistenceServiceProtocol {
    func fetchTournaments() -> [Tournament]
    func insert(_ tournament: Tournament)
    func delete(_ tournament: Tournament)
    func save()
}

@MainActor
final class PersistenceService: PersistenceServiceProtocol {

    // Holds the container itself, not just its context: a ModelContext does not keep
    // its owning ModelContainer alive, so a context outliving its container is a crash.
    private let modelContainer: ModelContainer
    private var modelContext: ModelContext { modelContainer.mainContext }

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func fetchTournaments() -> [Tournament] {
        let descriptor = FetchDescriptor<Tournament>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func insert(_ tournament: Tournament) {
        modelContext.insert(tournament)
    }

    func delete(_ tournament: Tournament) {
        modelContext.delete(tournament)
    }

    func save() {
        guard modelContext.hasChanges else { return }
        try? modelContext.save()
    }
}
