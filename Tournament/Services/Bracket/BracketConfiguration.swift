//
//  BracketConfiguration.swift
//  Casual Tournament
//

/// One slot in a bracket: a specific game, and whether it's the top or bottom position.
struct BracketSlot: Sendable, Equatable {
    let gameNumber: Int
    let isTop: Bool
}

/// Where a game's winner and loser advance to. `nil` means the result is terminal
/// (the grand final and the bracket-reset game advance nowhere).
struct GameAdvancement: Sendable, Equatable {
    let winnerDestination: BracketSlot?
    let loserDestination: BracketSlot?
}

/// Double-elimination bracket wiring for supported bracket sizes, ported verbatim from the
/// original hand-built `seeds`/`configs` tables. Game N's wiring is `advancements[size]![N-1]`.
enum BracketConfiguration {

    /// Standard tournament seeding order (1 vs 8, 4 vs 5, ...), indexed by bracket size.
    static let seeds: [Int: [Int]] = [
        8: [1, 8, 5, 4, 3, 6, 7, 2],
        16: [1, 16, 9, 8, 5, 12, 13, 4, 3, 14, 11, 6, 7, 10, 15, 2],
    ]

    static let advancements: [Int: [GameAdvancement]] = [
        8: makeAdvancements([
            (5, 9), (-5, -9), (6, 10), (-6, -10), (7, 12), (-7, 11), (8, 14),
            (15, -15), (-11, 0), (-12, 0), (13, 0), (-13, 0), (-14, 0), (-8, 0), (0, 0),
        ]),
        16: makeAdvancements([
            (9, 17), (-9, -17), (10, 18), (-10, -18), (11, 19), (-11, -19), (12, 20), (-12, -20),
            (13, 24), (-13, 23), (14, 22), (-14, 21), (15, 27), (-15, 28), (16, 30), (31, -31),
            (-21, 0), (-22, 0), (-23, 0), (-24, 0), (25, 0), (-25, 0), (26, 0), (-26, 0),
            (-27, 0), (-28, 0), (29, 0), (-29, 0), (-30, 0), (-16, 0), (0, 0),
        ]),
    ]

    /// Smallest supported bracket size that fits `count` teams.
    /// Precondition: `count` is between 5 and 16 — enforced by the Create Tournament screen.
    static func bracketSize(forTeamCount count: Int) -> Int {
        var size = 8
        while size < count {
            size *= 2
        }
        return size
    }

    private static func makeAdvancements(_ pairs: [(Int, Int)]) -> [GameAdvancement] {
        pairs.map { winner, loser in
            GameAdvancement(
                winnerDestination: winner == 0 ? nil : BracketSlot(gameNumber: abs(winner), isTop: winner > 0),
                loserDestination: loser == 0 ? nil : BracketSlot(gameNumber: abs(loser), isTop: loser > 0)
            )
        }
    }
}
