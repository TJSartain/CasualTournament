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
                    CreateTournamentView(
                        viewModel: CreateTournamentViewModel(
                            tournamentService: container.tournamentService,
                            persistenceService: container.persistenceService,
                            onTournamentCreated: { coordinator.beginTournament($0) }
                        )
                    )
                case .history:
                    HistoryView(
                        viewModel: HistoryViewModel(persistenceService: container.persistenceService),
                        onSelect: { coordinator.openTournament($0) }
                    )
                }
            }
            .navigationDestination(for: Tournament.self) { tournament in
                TournamentView(
                    viewModel: TournamentViewModel(
                        tournament: tournament,
                        tournamentService: container.tournamentService,
                        persistenceService: container.persistenceService
                    )
                )
            }
        }
    }
}
