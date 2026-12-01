//
//  FinalsPageView.swift
//  Casual Tournament
//

import SwiftUI

struct FinalsPageView: View {
    let viewModel: TournamentViewModel

    private var bracketSize: Int { viewModel.tournament.bracketSize }
    private var grandFinal: Game? { viewModel.game(number: bracketSize) }
    private var resetGame: Game? { viewModel.game(number: 2 * bracketSize - 1) }

    var body: some View {
        GeometryReader { proxy in
            let layout = FinalsLayout.layout(in: proxy.size)
            ZStack(alignment: .topLeading) {
                if let grandFinal {
                    GameConnectorView(number: grandFinal.number, state: .normal)
                        .frame(width: layout.grandFinal.connector.width, height: layout.grandFinal.connector.height)
                        .position(x: layout.grandFinal.connector.midX, y: layout.grandFinal.connector.midY)
                    badge(team: grandFinal.topTeam, frame: layout.grandFinal.topBadge, game: grandFinal)
                    badge(team: grandFinal.bottomTeam, frame: layout.grandFinal.bottomBadge, game: grandFinal)
                }
                if showResetBox, let resetGame {
                    GameConnectorView(number: resetGame.number, state: resetConnectorState)
                        .frame(width: layout.bracketReset.connector.width, height: layout.bracketReset.connector.height)
                        .position(x: layout.bracketReset.connector.midX, y: layout.bracketReset.connector.midY)
                    if showResetBadges {
                        badge(team: resetGame.topTeam, frame: layout.bracketReset.topBadge, game: resetGame)
                        badge(team: resetGame.bottomTeam, frame: layout.bracketReset.bottomBadge, game: resetGame)
                    }
                }
            }
        }
        .background(AppColors.background)
        .safeAreaInset(edge: .bottom) {
            if viewModel.hasEnded {
                standings
            }
        }
        .navigationTitle("Finals")
    }

    private func badge(team: Team?, frame: CGRect, game: Game) -> some View {
        TeamBadge(team: team, placeholder: nil, isEnabled: true) {
            if let team { viewModel.teamTapped(team, in: game) }
        }
        .frame(width: frame.width, height: frame.height)
        .position(x: frame.midX, y: frame.midY)
    }

    private var showResetBox: Bool {
        guard let grandFinal else { return false }
        // Hidden once the upper-bracket champion wins the grand final outright.
        return !(grandFinal.winner != nil && grandFinal.winner == grandFinal.topTeam)
    }

    private var showResetBadges: Bool {
        resetGame?.topTeam != nil
    }

    private var resetConnectorState: GameConnectorState {
        showResetBadges ? .normal : .optional
    }

    private var standings: some View {
        HStack(spacing: 16) {
            standing(place: "1st", team: viewModel.tournament.winner)
            standing(place: "2nd", team: viewModel.tournament.second)
            standing(place: "3rd", team: viewModel.tournament.third)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.6))
    }

    private func standing(place: String, team: Team?) -> some View {
        VStack {
            Text(place).font(.caption).foregroundStyle(.secondary)
            Text(team?.name ?? "—")
                .foregroundStyle(team.map { Color(hex: $0.topColorHex ?? "FFFFFF") } ?? .secondary)
        }
    }
}
