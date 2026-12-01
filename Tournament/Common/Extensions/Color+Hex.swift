//
//  Color+Hex.swift
//  Casual Tournament
//

import SwiftUI

extension Color {
    /// Parses "RRGGBB", "#RRGGBB", or shorthand "R"/"RG"/"RGB" hex strings. Falls back to `.clear`.
    init(hex: String) {
        var digits = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        digits.removeAll { $0 == "#" }
        switch digits.count {
        case 1: digits = String(repeating: digits, count: 6)
        case 2: digits = String(repeating: digits, count: 3)
        case 3: digits = digits.map { "\($0)\($0)" }.joined()
        default: break
        }
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else {
            self = .clear
            return
        }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
