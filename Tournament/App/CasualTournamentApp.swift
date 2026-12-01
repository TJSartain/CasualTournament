//
//  CasualTournamentApp.swift
//  Casual Tournament
//

import SwiftData
import SwiftUI

@main
struct CasualTournamentApp: App {

    @State private var container = DependencyContainer()

    init() {
        configureNavigationBarAppearance()
    }

    var body: some Scene {
        WindowGroup {
            AppCoordinatorView(container: container)
                .modelContainer(container.modelContainer)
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
