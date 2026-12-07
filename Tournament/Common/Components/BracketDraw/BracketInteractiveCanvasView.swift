//
//  BracketInteractiveCanvasView.swift
//  Casual Tournament
//

import SwiftUI

/// The zoomable/pannable bracket canvas plus the tap-to-decide interaction: tapping a
/// slot opens a confirmation sheet (record a win, with a score, or undo an existing
/// result). Shared by the Bracket Draw demo and a persisted tournament so neither
/// duplicates this flow — see `BracketInteracting`.
struct BracketInteractiveCanvasView<ViewModel: BracketInteracting>: View {
    let viewModel: ViewModel

    /// The match a tapped slot belongs to, while the "what do you want to do" sheet
    /// is up — `nil` the rest of the time, which is also what keeps the sheet hidden.
    @State private var pendingMatch: BracketSlotMatchInfo?
    /// The match currently asking for a score, once "Record Win" has been chosen —
    /// a separate piece of state so the two presentations never overlap.
    @State private var scoreEntryMatch: BracketSlotMatchInfo?
    @State private var winnerScoreText = ""
    @State private var loserScoreText = ""

    var body: some View {
        ZoomableScrollView(contentSize: viewModel.layout.canvasSize) {
            BracketCanvasDrawView(layout: viewModel.layout, style: viewModel.style) { node in
                pendingMatch = viewModel.matchInfo(for: node)
            }
        }
        .confirmationDialog(
            pendingMatch.map { "\($0.competitor.displayName) vs. \($0.opponent.displayName)" } ?? "",
            isPresented: Binding(get: { pendingMatch != nil }, set: { if $0 == false { pendingMatch = nil } }),
            presenting: pendingMatch
        ) { match in
            Button("Record Win for \(match.competitor.displayName)") {
                winnerScoreText = ""
                loserScoreText = ""
                scoreEntryMatch = match
            }
            if match.hasExistingResult {
                Button("Undo Result", role: .destructive) {
                    viewModel.undoResult(match.matchID)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert(
            "Enter Score",
            isPresented: Binding(get: { scoreEntryMatch != nil }, set: { if $0 == false { scoreEntryMatch = nil } }),
            presenting: scoreEntryMatch
        ) { match in
            TextField("\(match.competitor.displayName) score", text: $winnerScoreText)
                .keyboardType(.numberPad)
            TextField("\(match.opponent.displayName) score", text: $loserScoreText)
                .keyboardType(.numberPad)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                guard let winnerScore = Int(winnerScoreText), let loserScore = Int(loserScoreText) else { return }
                viewModel.recordWin(matchID: match.matchID, winner: match.competitor, winnerScore: winnerScore, loserScore: loserScore)
            }
            .disabled(isScoreEntryValid == false)
        } message: { match in
            Text("\(match.competitor.displayName) defeated \(match.opponent.displayName)")
        }
    }

    private var isScoreEntryValid: Bool {
        guard let winnerScore = Int(winnerScoreText), let loserScore = Int(loserScoreText) else { return false }
        return winnerScore >= 0 && loserScore >= 0 && winnerScore > loserScore
    }
}

extension BracketCompetitor {
    var displayName: String { name ?? seed.map { "Seed \($0)" } ?? "TBD" }
}
