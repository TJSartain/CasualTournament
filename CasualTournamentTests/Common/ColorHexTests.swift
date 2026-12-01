//
//  ColorHexTests.swift
//  CasualTournamentTests
//

import SwiftUI
import Testing
@testable import Casual_Tournament

struct ColorHexTests {

    private func resolved(_ hex: String) -> Color.Resolved {
        Color(hex: hex).resolve(in: EnvironmentValues())
    }

    @Test func parsesSixDigitHex() {
        let color = resolved("FF0000")
        #expect(color.red > 0.99)
        #expect(color.green < 0.01)
        #expect(color.blue < 0.01)
    }

    @Test func ignoresLeadingHash() {
        #expect(resolved("#00F9C9") == resolved("00F9C9"))
    }

    @Test func parsesShorthandHex() {
        #expect(resolved("FFF") == resolved("FFFFFF"))
    }

    @Test func fallsBackToClearForInvalidInput() {
        #expect(resolved("not-a-color") == Color.clear.resolve(in: EnvironmentValues()))
    }
}

struct TeamColorPaletteTests {

    @Test func everyGradientIsAValidSixDigitHexPair() {
        for gradient in TeamColorPalette.gradients {
            #expect(gradient.topHex.count == 6)
            #expect(gradient.bottomHex.count == 6)
            #expect(UInt32(gradient.topHex, radix: 16) != nil)
            #expect(UInt32(gradient.bottomHex, radix: 16) != nil)
        }
    }

    @Test func paletteMatchesLegacyColorCount() {
        #expect(TeamColorPalette.gradients.count == 17)
    }
}
