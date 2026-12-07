//
//  BracketFinalResultsView.swift
//  Casual Tournament
//

import SwiftUI

/// The 1st–4th place summary shown below a connected Finals bracket, mirroring the
/// small results box in the T16 reference. Purely a readout — never interactive, unlike
/// the slots above it.
struct BracketFinalResultsView: View {
    let results: BracketFinalResults
    let style: BracketStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(results.placements, id: \.place) { placement in
                HStack(spacing: 8) {
                    Text(placement.sourceLabel)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.red)
                        .frame(width: 36, alignment: .leading)

                    Text(placement.competitor?.name ?? placement.competitor?.seed.map { "Seed \($0)" } ?? "TBD")
                        .font(.system(size: 13))
                        .lineLimit(1)
                        .foregroundStyle(.primary)

                    Spacer(minLength: 8)

                    if let medalImageName = medalImageName(for: placement.place) {
                        Image(medalImageName)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                    } else {
                        Text(ordinal(placement.place))
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(ordinal(placement.place)) place, \(placement.competitor?.name ?? "to be determined")")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .overlay(RoundedRectangle(cornerRadius: style.cornerRadius).stroke(style.lineColor, lineWidth: style.lineWidth))
    }

    private func ordinal(_ place: Int) -> String {
        switch place {
        case 1: "1st"
        case 2: "2nd"
        case 3: "3rd"
        default: "\(place)th"
        }
    }

    private func medalImageName(for place: Int) -> String? {
        switch place {
        case 1: "first-place"
        case 2: "second-place"
        case 3: "third-place"
        default: nil
        }
    }
}

#Preview {
    BracketFinalResultsView(
        results: BracketFinalResults(
            frame: CGRect(x: 0, y: 0, width: 220, height: 120),
            placements: [
                BracketPlacement(place: 1, competitor: BracketCompetitor(name: "Thomas Jefferson"), sourceLabel: "W-17"),
                BracketPlacement(place: 2, competitor: BracketCompetitor(name: "A&M Consolidated"), sourceLabel: "L-17"),
                BracketPlacement(place: 3, competitor: BracketCompetitor(name: "Baton Rouge"), sourceLabel: "L-N"),
                BracketPlacement(place: 4, competitor: BracketCompetitor(name: "Montgomery Blair"), sourceLabel: "L-M"),
            ]
        ),
        style: BracketStyle()
    )
    .padding()
    .background(Color.black)
}
