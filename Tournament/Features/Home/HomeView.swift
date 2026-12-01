//
//  HomeView.swift
//  Casual Tournament
//

import SwiftUI

struct HomeView: View {

    @State private var viewModel: HomeViewModel
    var onCreateTapped: () -> Void
    var onHistoryTapped: () -> Void

    init(viewModel: HomeViewModel, onCreateTapped: @escaping () -> Void, onHistoryTapped: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onCreateTapped = onCreateTapped
        self.onHistoryTapped = onHistoryTapped
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(viewModel.appName)
                .font(.largeTitle.bold())
                .foregroundStyle(.white)
            Text(viewModel.versionText)
                .foregroundStyle(.secondary)
            Text("iTrinity Inc.")
                .foregroundStyle(.secondary)
            Spacer()
            Button("Create a Tournament", action: onCreateTapped)
                .buttonStyle(.borderedProminent)
                .tint(AppColors.accent)
            Button("Past Tournaments", action: onHistoryTapped)
                .buttonStyle(.bordered)
                .tint(.white)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    HomeView(viewModel: HomeViewModel(), onCreateTapped: {}, onHistoryTapped: {})
}
