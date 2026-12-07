//
//  TournamentView.swift
//  Casual Tournament
//

import SwiftUI

struct TournamentView: View {
    let viewModel: TournamentViewModel

    var body: some View {
        VStack(spacing: 0) {
            Picker(
                "Bracket",
                selection: Binding(get: { viewModel.selectedSection }, set: { viewModel.selectedSection = $0 })
            ) {
                ForEach(availableSections, id: \.self) { section in
                    Text(section.title).tag(section)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 8)
            .accessibilityLabel("Bracket section")

            BracketInteractiveCanvasView(viewModel: viewModel)
        }
        .background(AppColors.background)
        .navigationTitle(viewModel.tournament.name)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Oops", isPresented: errorAlertBinding) {
            Button("OK") { viewModel.alertMessage = nil }
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    /// No Elimination bracket exists at all in single elimination, so that segment
    /// is hidden rather than left to show an empty canvas — see `BracketControlsOverlay`.
    private var availableSections: [BracketSection] {
        BracketSection.allCases.filter { viewModel.tournament.isDoubleElimination || $0 != .losers }
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(get: { viewModel.alertMessage != nil }, set: { if !$0 { viewModel.alertMessage = nil } })
    }
}
