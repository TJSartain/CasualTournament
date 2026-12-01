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
    /// Precondition: `count` is between 4 and 64 — enforced by the Create Tournament screen.
    static func bracketSize(forTeamCount count: Int) -> Int {
        var size = 8
        while size < count {
            size *= 2
        }
        return size
    }

    /// Standard tournament seeding order (1 vs 8, 4 vs 5, ...) for a bracket of the given size,
    /// computed via the standard seed-complement algorithm rather than a hand-built table.
    static func seeds(forBracketSize size: Int) -> [Int] {
        var targetSize = size
        if (targetSize & (targetSize - 1)) != 0 {
            targetSize = 1 << (targetSize.bitWidth - targetSize.leadingZeroBitCount - 1)
            if targetSize < size { targetSize <<= 1 }
        }

        var result = [1, 2]
        while result.count < targetSize {
            let complement = 2 * result.count + 1

            // Insert blanks at the positions that will hold each existing seed's complement.
            var insertPos = 1
            while result.count < complement - 1 {
                result.insert(0, at: insertPos)
                result.insert(0, at: insertPos + 1)
                insertPos += 4
            }

            // Fill blanks by pairing and complementing.
            for i in stride(from: 0, to: result.count - 1, by: 2) {
                let val1 = result[i]
                let val2 = result[i + 1]
                if val1 == 0 { result[i] = complement - val2 }
                if val2 == 0 { result[i + 1] = complement - val1 }
            }
        }
        return result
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
