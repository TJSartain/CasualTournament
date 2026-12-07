//
//  BracketConfiguration.swift
//  Casual Tournament
//

/// Seeding math shared by every bracket in the app — `DoubleEliminationBuilder`
/// computes each match's wiring on the fly, so this is the only piece of fixed
/// configuration a bracket still needs.
enum BracketConfiguration {

    /// Smallest power of two that fits `count` teams, with a floor of 8 (a persisted
    /// tournament's minimum size — see `CreateTournamentViewModel.teamCountRange`).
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
}
