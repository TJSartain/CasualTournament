//
//  BracketCanvas.swift
//  Casual Tournament
//

import SwiftUI

/// Renders a set of bracket games (connector + two badges each) plus a trailing
/// champion-preview badge and winner line — shared by the Upper and Lower bracket
/// pages, which differ only in how their game geometry is computed.
struct BracketCanvas: View {
    let viewModel: TournamentViewModel
    let gameFrames: [Int: GameFrame]
    let championBadge: CGRect
    let championTeam: Team?
    let winnerLine: (start: CGPoint, end: CGPoint)

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(gameFrames.keys.sorted(), id: \.self) { number in
                if let game = viewModel.game(number: number), let frame = gameFrames[number],
                   viewModel.isByeGame(number: number) == false {
                    GameConnectorView(number: number, state: .normal)
                        .frame(width: frame.connector.width, height: frame.connector.height)
                        .position(x: frame.connector.midX, y: frame.connector.midY)

                    badge(team: game.topTeam, placeholder: viewModel.placeholder(for: game, top: true), frame: frame.topBadge) {
                        if let team = game.topTeam { viewModel.teamTapped(team, in: game) }
                    }
                    badge(team: game.bottomTeam, placeholder: viewModel.placeholder(for: game, top: false), frame: frame.bottomBadge) {
                        if let team = game.bottomTeam { viewModel.teamTapped(team, in: game) }
                    }
                }
            }

            Canvas { context, _ in
                var path = Path()
                path.move(to: winnerLine.start)
                path.addLine(to: winnerLine.end)
                context.stroke(path, with: .color(AppColors.accent), style: StrokeStyle(lineWidth: 1, lineCap: .square))
            }
            .allowsHitTesting(false)

            badge(team: championTeam, placeholder: nil, frame: championBadge) {}
        }
    }

    private func badge(team: Team?, placeholder: String?, frame: CGRect, onTap: @escaping () -> Void) -> some View {
        TeamBadge(team: team, placeholder: placeholder, isEnabled: true, onTap: onTap)
            .frame(width: frame.width, height: frame.height)
            .position(x: frame.midX, y: frame.midY)
    }
}
