//
//  BracketInteractiveCanvasView.swift
//  Casual Tournament
//

import SwiftUI

/// The zoomable/pannable bracket canvas plus the tap-to-decide interaction. Tapping an
/// undecided match's slot records that competitor as the winner (scoring is optional);
/// tapping an already-decided match asks whether to re-enter the score or undo it.
/// Shared by the Bracket Draw demo and a persisted tournament so neither duplicates this
/// flow — see `BracketInteracting`.
struct BracketInteractiveCanvasView<ViewModel: BracketInteracting>: View {
    let viewModel: ViewModel

    /// The match a tapped, already-decided slot belongs to, while the "what do you
    /// want to do" sheet is up — `nil` the rest of the time, which is also what keeps
    /// the sheet hidden.
    @State private var pendingMatch: BracketSlotMatchInfo?
    /// The match currently asking for a score — set directly on tapping an undecided
    /// match, or after choosing "Enter Score" on a decided one.
    @State private var scoreEntryMatch: BracketSlotMatchInfo?

    var body: some View {
        ZoomableScrollView(contentSize: viewModel.layout.canvasSize) {
            BracketCanvasDrawView(layout: viewModel.layout, style: viewModel.style) { node in
                guard let match = viewModel.matchInfo(for: node) else { return }
                if match.hasExistingResult {
                    pendingMatch = match
                } else {
                    scoreEntryMatch = match
                }
            }
        }
        .confirmationDialog(
            pendingMatch.map { "\($0.competitor.displayName) vs. \($0.opponent.displayName)" } ?? "",
            isPresented: Binding(get: { pendingMatch != nil }, set: { if $0 == false { pendingMatch = nil } }),
            presenting: pendingMatch
        ) { match in
            Button("Record Win for \(match.competitor.displayName)") {
                scoreEntryMatch = match
            }
            Button("Undo Result", role: .destructive) {
                viewModel.undoResult(match.matchID)
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(item: $scoreEntryMatch) { match in
            // Whichever slot was tapped is the winner — the score, if entered at all, is
            // just supporting detail, not what decides the outcome.
            BracketScoreEntryView(match: match) { winnerScore, loserScore in
                viewModel.recordWin(matchID: match.matchID, winner: match.competitor, winnerScore: winnerScore, loserScore: loserScore)
            }
            .presentationDetents([.height(260)])
        }
    }
}

/// A sheet (rather than a SwiftUI `.alert`) for score entry — alerts with more than one
/// `TextField` don't reliably accept keyboard input, so this uses a plain `Form` instead.
/// Owns its own text state rather than taking bindings from the presenting view — bindings
/// reaching across the `.sheet` boundary caused the presenting view to re-render on every
/// keystroke, which broke typing past the first character.
private struct BracketScoreEntryView: View {
    let match: BracketSlotMatchInfo
    /// `(winner's score, loser's score)` — both `nil` if the score was left blank.
    let onSave: (Int?, Int?) -> Void

    @State private var winnerScoreText = ""
    @State private var loserScoreText = ""
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?

    private enum Field {
        case winner
        case loser
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Enter Score (Optional)") {
                    LabeledContent(match.competitor.displayName) {
                        TextField("Score", text: $winnerScoreText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .focused($focusedField, equals: .winner)
                    }
                    LabeledContent(match.opponent.displayName) {
                        TextField("Score", text: $loserScoreText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .focused($focusedField, equals: .loser)
                    }
                }
            }
            .navigationTitle("\(match.competitor.displayName) defeated \(match.opponent.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(Int(winnerScoreText), Int(loserScoreText))
                        dismiss()
                    }
                    .disabled(isScoreEntryValid == false)
                }
            }
        }
    }

    /// Valid when both fields are blank (no score recorded) or both parse to a
    /// non-negative winner-beats-loser pair — a half-entered score can't be saved.
    private var isScoreEntryValid: Bool {
        if winnerScoreText.isEmpty, loserScoreText.isEmpty { return true }
        guard let winnerScore = Int(winnerScoreText), let loserScore = Int(loserScoreText) else { return false }
        return winnerScore >= 0 && loserScore >= 0 && winnerScore > loserScore
    }
}

extension BracketCompetitor {
    var displayName: String { name ?? seed.map { "Seed \($0)" } ?? "TBD" }
}
