//
//  TeamDraft.swift
//  Casual Tournament
//

import Foundation

/// A team as the user is still editing it on the Create Tournament screen — not yet
/// backed by SwiftData. Nothing touches persistence until the tournament actually begins.
struct TeamDraft: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var topColorHex: String
    var bottomColorHex: String
}
