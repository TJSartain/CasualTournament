//
//  BracketControlsOverlay.swift
//  Casual Tournament
//

import SwiftUI

/// A floating panel of drawing controls, meant to sit as a fixed overlay above the
/// zoomable/pannable bracket canvas (never inside it, or it would pan and zoom along with
/// the drawing). Holds the competitor count and which of the three double-elimination
/// brackets — winners, losers, finals — is currently drawn.
struct BracketControlsOverlay: View {
    @Binding var section: BracketSection
    @Binding var competitorCount: Int

    var body: some View {
        VStack(spacing: 10) {
            Picker("Bracket", selection: $section) {
                ForEach(BracketSection.allCases, id: \.self) { section in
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
    return BracketControlsOverlay(section: $section, competitorCount: $count)
        .padding()
        .background(Color.black)
}
