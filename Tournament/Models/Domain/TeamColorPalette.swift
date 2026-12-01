//
//  TeamColorPalette.swift
//  Casual Tournament
//

/// A gradient used to color a team's badge, top-to-bottom.
struct TeamColorGradient: Sendable, Equatable {
    let topHex: String
    let bottomHex: String
}

enum TeamColorPalette {
    static let gradients: [TeamColorGradient] = [
        .init(topHex: "30CFD0", bottomHex: "330867"),
        .init(topHex: "2575FC", bottomHex: "6A11CB"),
        .init(topHex: "E5B2CA", bottomHex: "7028E4"),
        .init(topHex: "CC208E", bottomHex: "6713D2"),
        .init(topHex: "F6007F", bottomHex: "38001D"),
        .init(topHex: "FFB199", bottomHex: "FF0844"),
        .init(topHex: "F093FB", bottomHex: "F5576C"),
        .init(topHex: "F9D423", bottomHex: "F83600"),
        .init(topHex: "1D986C", bottomHex: "92F8B7"),
        .init(topHex: "F0F1B5", bottomHex: "155159"),
        .init(topHex: "4AA0AD", bottomHex: "25262B"),
        .init(topHex: "50E112", bottomHex: "397107"),
        .init(topHex: "F53F42", bottomHex: "7C1000"),
        .init(topHex: "9133E5", bottomHex: "531971"),
        .init(topHex: "32ACF7", bottomHex: "055188"),
        .init(topHex: "FFC338", bottomHex: "AC610B"),
        .init(topHex: "00F9C9", bottomHex: "006551"),
    ]
}
