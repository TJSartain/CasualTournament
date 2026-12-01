//
//  UpperBracketPageView.swift
//  Casual Tournament
//

import SwiftUI

struct UpperBracketPageView: View {
    let viewModel: TournamentViewModel

    var body: some View {
        // GeometryReader is required (not a default layout tool) because the legacy
        // bracket geometry is explicitly computed from the container's size.
        GeometryReader { proxy in
            let bracketSize = viewModel.tournament.bracketSize
            let noTopGame = viewModel.isByeGame(number: 1)
            let noBottomGame = viewModel.isByeGame(number: bracketSize / 2)
            let layout = UpperBracketLayout.layout(
                bracketSize: bracketSize, in: proxy.size, noTopGame: noTopGame, noBottomGame: noBottomGame
            )
            BracketCanvas(
                viewModel: viewModel,
                gameFrames: layout.gameFrames,
                championBadge: layout.championBadge,
                championTeam: viewModel.game(number: bracketSize)?.topTeam,
                winnerLine: layout.winnerLine
            )
        }
        .background(AppColors.background)
        .navigationTitle("Upper Bracket")
    }
}
