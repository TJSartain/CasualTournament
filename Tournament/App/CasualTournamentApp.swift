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
                .background(Color.black)
                .preferredColorScheme(.dark)
        }
    }

    // Matches the legacy app's black bar / teal title look; no SwiftUI API covers
    // per-title-font navigation bar styling, so this stays UIKit-appearance-based.
    private func configureNavigationBarAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .black
        appearance.titleTextAttributes = [
            .foregroundColor: UIColor(red: 0, green: 249 / 255, blue: 201 / 255, alpha: 1),
            .font: UIFont.systemFont(ofSize: 27),
        ]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().tintColor = UIColor(red: 0, green: 249 / 255, blue: 201 / 255, alpha: 1)
    }
}
