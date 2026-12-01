//
//  TeamBadge.swift
//  Casual Tournament
//

import SwiftUI

/// One team slot in a bracket game — a gradient-filled name badge once a team is
/// assigned, or an empty/dashed placeholder before that. Ported from the legacy
/// `TeamButton` (gradient fill, 7pt corner radius, dashed border for "Loser of N" slots).
struct TeamBadge: View {
    let team: Team?
    let placeholder: String?
    let isEnabled: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(team?.name ?? placeholder ?? "")
                .font(.system(size: 13))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(team != nil ? .white : .gray)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay(dashedBorder)
        .disabled(isEnabled == false || team == nil)
        .accessibilityLabel(team?.name ?? placeholder ?? "Empty slot")
    }

    @ViewBuilder
    private var background: some View {
        if let team {
            LinearGradient(
                colors: [Color(hex: team.topColorHex ?? "FFFFFF"), Color(hex: team.bottomColorHex ?? "FFFFFF")],
                startPoint: .top,
                endPoint: .bottom
            )
        } else {
            Color.clear
        }
    }

    @ViewBuilder
    private var dashedBorder: some View {
        if team == nil, let placeholder, placeholder.hasPrefix("Loser") {
            RoundedRectangle(cornerRadius: 7)
                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [5, 3]))
                .foregroundStyle(.gray)
        }
    }
}
