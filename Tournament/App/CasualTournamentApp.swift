//
//  CasualTournamentApp.swift
//  Casual Tournament
//

import SwiftUI

@main
struct CasualTournamentApp: App {

    init() {
        configureNavigationBarAppearance()
    }

    var body: some Scene {
        WindowGroup {
            // Placeholder root view — replaced by AppCoordinatorView in Phase 4.
            Text(AppVersion.full)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppColors.background)
                .preferredColorScheme(.dark)
        }
    }

    // Matches the legacy app's black bar / teal title look; no SwiftUI API covers
    // per-title-font navigation bar styling, so this stays UIKit-appearance-based.
    private func configureNavigationBarAppearance() {
        let accent = UIColor(AppColors.accent)
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(AppColors.background)
        appearance.titleTextAttributes = [
            .foregroundColor: accent,
            .font: UIFont.systemFont(ofSize: 27),
        ]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().tintColor = accent
    }
}
