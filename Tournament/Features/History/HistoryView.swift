//
//  HistoryView.swift
//  Casual Tournament
//

import SwiftUI

struct HistoryView: View {

    @State private var viewModel: HistoryViewModel
    var onSelect: (Tournament) -> Void

    init(viewModel: HistoryViewModel, onSelect: @escaping (Tournament) -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onSelect = onSelect
    }

    var body: some View {
        Group {
            if viewModel.tournaments.isEmpty {
                Text("You have no tournaments.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(viewModel.tournaments) { tournament in
                        TournamentRow(tournament: tournament)
                            .contentShape(Rectangle())
                            .onTapGesture { onSelect(tournament) }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    viewModel.deleteTournament(tournament)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .tint(AppColors.deleteAction)
                            }
                    }
                }
                .listStyle(.plain)
            }
        }
        .background(AppColors.background)
        .navigationTitle("Past Tournaments")
        .task { viewModel.onAppear() }
    }
}
