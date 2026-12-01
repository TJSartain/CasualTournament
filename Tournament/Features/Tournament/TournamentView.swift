//
//  TournamentView.swift
//  Casual Tournament
//

import SwiftUI

struct TournamentView: View {
    let viewModel: TournamentViewModel

    var body: some View {
        TabView {
            UpperBracketPageView(viewModel: viewModel)
            LowerBracketPageView(viewModel: viewModel)
            FinalsPageView(viewModel: viewModel)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        .navigationTitle(viewModel.tournament.name)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Oops", isPresented: errorAlertBinding) {
            Button("OK") { viewModel.alertMessage = nil }
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(get: { viewModel.alertMessage != nil }, set: { if !$0 { viewModel.alertMessage = nil } })
    }
}
