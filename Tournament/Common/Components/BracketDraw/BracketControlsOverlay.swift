//
//  BracketControlsOverlay.swift
//  Casual Tournament
//

import SwiftUI

/// A floating panel of drawing controls, meant to sit as a fixed overlay above the
/// zoomable/pannable bracket canvas (never inside it, or it would pan and zoom along with
/// the drawing). Currently holds a single function: editing the competitor count.
struct BracketControlsOverlay: View {
    @Binding var competitorCount: Int

    var body: some View {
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
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Competitors, \(competitorCount)")
    }
}

#Preview {
    @Previewable @State var count = 8
    return BracketControlsOverlay(competitorCount: $count)
        .padding()
        .background(Color.black)
}
