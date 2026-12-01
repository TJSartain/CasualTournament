//
//  AppCoordinator.swift
//  Casual Tournament
//

import SwiftUI

@Observable
@MainActor
final class AppCoordinator {
    var path = NavigationPath()

    func showCreate() {
        path.append(AppRoute.create)
    }

    func showHistory() {
        path.append(AppRoute.history)
    }

    func showBracketDraw() {
        path.append(AppRoute.bracketDraw)
    }

    /// Opens a tournament from History — pushed normally, so back returns to History.
    func openTournament(_ tournament: Tournament) {
        path.append(tournament)
    }

    /// Opens a tournament just created from the Create screen, replacing it on the
    /// stack — matches the legacy ReplaceSegue: there's no way back to the create form.
    func beginTournament(_ tournament: Tournament) {
        if !path.isEmpty {
            path.removeLast()
        }
        path.append(tournament)
    }

    func popToRoot() {
        path = NavigationPath()
    }
}
