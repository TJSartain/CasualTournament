//
//  TournamentRow.swift
//  Casual Tournament
//

import SwiftUI

struct TournamentRow: View {
    let tournament: Tournament

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(tournament.name)
                .font(.headline)
            Text(tournament.date, format: .dateTime.month(.wide).year())
                .font(.subheadline)
            Text(tournament.location)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            standings
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var standings: some View {
        if let winner = tournament.winner {
            HStack(spacing: 8) {
                teamLabel(winner)
                if let second = tournament.second {
                    teamLabel(second)
                    if let third = tournament.third {
                        teamLabel(third)
                    }
                }
            }
        } else {
            Text("In Progress")
                .foregroundStyle(.white)
        }
    }

    private func teamLabel(_ team: Team) -> some View {
        Text(team.name)
            .foregroundStyle(Color(hex: team.topColorHex ?? "FFFFFF"))
    }
}

#Preview {
    let tournament = Tournament(name: "Casual Cup", location: "Community Gym", date: .now)
    List {
        TournamentRow(tournament: tournament)
    }
}
