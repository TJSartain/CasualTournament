//
//  BracketDrawView.swift
//  Casual Tournament
//

import SwiftUI

/// Standalone demo screen: a zoomable/pannable portal onto the full bracket canvas.
/// Independent of `TournamentView`'s double-elimination bracket pages — renders a
/// single-elimination winner's bracket from a `BracketDrawViewModel`.
struct BracketDrawView: View {
    @State private var viewModel: BracketDrawViewModel

    init(viewModel: BracketDrawViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZoomableScrollView(contentSize: viewModel.layout.canvasSize) {
            BracketCanvasDrawView(layout: viewModel.layout, style: viewModel.style)
        }
        .background(AppColors.background)
        .navigationTitle("Bracket Draw")
        .navigationBarTitleDisplayMode(.inline)
        .overlay(alignment: .top) {
            BracketControlsOverlay(
                competitorCount: Binding(
                    get: { viewModel.competitorCount },
                    set: { viewModel.competitorCount = $0 }
                )
            )
            .padding(.top, 8)
        }
    }
}

#Preview {
    NavigationStack {
        BracketDrawView(viewModel: BracketDrawViewModel())
    }
}
