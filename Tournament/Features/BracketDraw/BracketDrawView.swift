//
//  BracketDrawView.swift
//  Casual Tournament
//

import SwiftUI

/// Standalone demo screen: a zoomable/pannable portal onto the full bracket canvas.
/// Independent of the persisted `TournamentView` — renders an in-memory double-elimination
/// draw from a `BracketDrawViewModel`.
struct BracketDrawView: View {
    @State private var viewModel: BracketDrawViewModel
    /// Where the controls panel settled after its last drag — an offset from its
    /// default top-center placement, so the panel can be pulled aside when it covers
    /// part of the bracket the user wants to see.
    @State private var controlsPosition: CGSize = .zero
    @State private var controlsDragTranslation: CGSize = .zero

    init(viewModel: BracketDrawViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        BracketInteractiveCanvasView(viewModel: viewModel)
            .background(AppColors.background)
            .navigationTitle("Bracket Draw — \(viewModel.selectedSection.title)")
            .navigationBarTitleDisplayMode(.inline)
            .overlay(alignment: .top) {
                BracketControlsOverlay(
                    section: Binding(
                        get: { viewModel.selectedSection },
                        set: { viewModel.selectedSection = $0 }
                    ),
                    competitorCount: Binding(
                        get: { viewModel.competitorCount },
                        set: { viewModel.competitorCount = $0 }
                    ),
                    isDoubleElimination: Binding(
                        get: { viewModel.isDoubleElimination },
                        set: { viewModel.isDoubleElimination = $0 }
                    ),
                    thirdPlaceRanking: Binding(
                        get: { viewModel.thirdPlaceRanking },
                        set: { viewModel.thirdPlaceRanking = $0 }
                    )
                )
                .padding(.top, 8)
                .offset(
                    x: controlsPosition.width + controlsDragTranslation.width,
                    y: controlsPosition.height + controlsDragTranslation.height
                )
                .gesture(
                    DragGesture()
                        .onChanged { controlsDragTranslation = $0.translation }
                        .onEnded { value in
                            controlsPosition.width += value.translation.width
                            controlsPosition.height += value.translation.height
                            controlsDragTranslation = .zero
                        }
                )
            }
    }
}

#Preview {
    NavigationStack {
        BracketDrawView(viewModel: BracketDrawViewModel())
    }
}
