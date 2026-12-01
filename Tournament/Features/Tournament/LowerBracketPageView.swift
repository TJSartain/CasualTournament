//
//  LowerBracketPageView.swift
//  Casual Tournament
//

import SwiftUI

struct LowerBracketPageView: View {
    let viewModel: TournamentViewModel

    var body: some View {
        GeometryReader { proxy in
            let bracketSize = viewModel.tournament.bracketSize
            let allByes = LowerBracketLayout.firstRoundGameNumbers(bracketSize: bracketSize)
                .allSatisfy { viewModel.isByeGame(number: $0) }
            let boundary = LowerBracketLayout.boundaryGameNumbers(bracketSize: bracketSize, allByes: allByes)
            let layout = LowerBracketLayout.layout(
                bracketSize: bracketSize,
                in: proxy.size,
                allByes: allByes,
                noTopGame: viewModel.isByeGame(number: boundary.top),
                noBottomGame: viewModel.isByeGame(number: boundary.bottom)
            )
            BracketCanvas(
                viewModel: viewModel,
                gameFrames: layout.gameFrames,
                championBadge: layout.championBadge,
                championTeam: viewModel.game(number: bracketSize)?.bottomTeam,
                winnerLine: layout.winnerLine
            )
        }
        .background(AppColors.background)
        .navigationTitle("Lower Bracket")
    }
}
