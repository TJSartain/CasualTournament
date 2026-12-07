//
//  BracketControlsOverlay.swift
//  Casual Tournament
//

import SwiftUI

/// A floating panel of drawing controls, meant to sit as a fixed overlay above the
/// zoomable/pannable bracket canvas (never inside it, or it would pan and zoom along with
/// the drawing). Holds the competitor count, the tournament format (double- vs.
/// single-elimination and whether 3rd/4th place are ranked), and which bracket
/// `layout` is currently drawn.
struct BracketControlsOverlay: View {
    @Binding var section: BracketSection
    @Binding var competitorCount: Int
    @Binding var isDoubleElimination: Bool
    @Binding var thirdPlaceRanking: ThirdPlaceRanking

    /// No Elimination bracket exists at all in single elimination, so that segment
    /// is hidden rather than left to show an empty canvas.
    private var availableSections: [BracketSection] {
        BracketSection.allCases.filter { isDoubleElimination || $0 != .losers }
    }

    var body: some View {
        VStack(spacing: 10) {
            Picker("Bracket", selection: $section) {
                ForEach(availableSections, id: \.self) { section in
                    Text(section.title).tag(section)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Bracket section")

            HStack(spacing: 12) {
                Text("Competitors")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Stepper(value: $competitorCount, in: BracketDrawBuilder.competitorCountRange) {
                    Text("\(competitorCount)")
                        .font(.body.monospacedDigit())
                        .frame(minWidth: 28)
                }
                .fixedSize()
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Competitors, \(competitorCount)")

            Toggle("Double Elimination", isOn: $isDoubleElimination)
                .font(.caption)

            if isDoubleElimination {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rank 3rd/4th Place")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Picker("Rank 3rd/4th place", selection: $thirdPlaceRanking) {
                        ForEach(ThirdPlaceRanking.allCases, id: \.self) { ranking in
                            Text(ranking.title).tag(ranking)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Rank 3rd and 4th place")
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .frame(maxWidth: 280)
    }
}

#Preview {
    @Previewable @State var section = BracketSection.winners
    @Previewable @State var count = 8
    @Previewable @State var isDoubleElimination = true
    @Previewable @State var thirdPlaceRanking = ThirdPlaceRanking.thirdAndFourth
    return BracketControlsOverlay(
        section: $section, competitorCount: $count,
        isDoubleElimination: $isDoubleElimination, thirdPlaceRanking: $thirdPlaceRanking
    )
    .padding()
    .background(Color.black)
}
