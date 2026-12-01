//
//  AppCoordinatorView.swift
//  Casual Tournament
//

import SwiftUI

struct AppCoordinatorView: View {

    let container: DependencyContainer
    @State private var coordinator = AppCoordinator()

    var body: some View {
        NavigationStack(path: $coordinator.path) {
            HomeView(
                viewModel: HomeViewModel(),
                onCreateTapped: { coordinator.showCreate() },
                onHistoryTapped: { coordinator.showHistory() }
            )
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .create:
                    // Replaced by the real Create Tournament screen in Phase 5.
                    Text("Create Tournament — coming in Phase 5")
                case .history:
                    HistoryView(
                        viewModel: HistoryViewModel(persistenceService: container.persistenceService),
                        onSelect: { coordinator.openTournament($0) }
                    )
                }
            }
            .navigationDestination(for: Tournament.self) { tournament in
                // Replaced by the real bracket viewer in Phase 6.
                Text(tournament.name)
                    .navigationTitle(tournament.name)
            }
        }
    }
}
