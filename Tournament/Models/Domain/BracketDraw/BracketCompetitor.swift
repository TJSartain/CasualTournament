//
//  BracketCompetitor.swift
//  Casual Tournament
//

import Foundation

/// One entrant in a drawn bracket — a team/individual, a placeholder seed, or a bye.
/// Independent of the SwiftData `Team` model: this bracket is a pure drawing, not a
/// persisted tournament.
struct BracketCompetitor: Identifiable, Equatable, Sendable {
    let id: UUID
    var name: String?
    var seed: Int?
    var logoName: String?
    var score: Int?
    var isBye: Bool

    init(
        id: UUID = UUID(),
        name: String? = nil,
        seed: Int? = nil,
        logoName: String? = nil,
        score: Int? = nil,
        isBye: Bool = false
    ) {
        self.id = id
        self.name = name
        self.seed = seed
        self.logoName = logoName
        self.score = score
        self.isBye = isBye
    }

    static func bye(seed: Int? = nil) -> BracketCompetitor {
        BracketCompetitor(name: "Bye", seed: seed, isBye: true)
    }
}
