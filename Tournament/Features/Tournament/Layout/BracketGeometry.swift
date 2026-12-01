//
//  BracketGeometry.swift
//  Casual Tournament
//

import Foundation

/// Fixed badge size shared by every bracket layout, ported verbatim from the legacy
/// `teamLabelWidth`/`teamLabelHeight` constants (116x36).
enum BracketMetrics {
    static let teamLabelWidth: CGFloat = 116
    static let teamLabelHeight: CGFloat = 36
}

/// The geometry for one game: the connector box (drawn lines + game number) and the
/// two team badges positioned at its top/bottom edges.
struct GameFrame: Equatable {
    let connector: CGRect
    let topBadge: CGRect
    let bottomBadge: CGRect

    static func badges(centeredOn connector: CGRect) -> (top: CGRect, bottom: CGRect) {
        let width = BracketMetrics.teamLabelWidth
        let height = BracketMetrics.teamLabelHeight
        let top = CGRect(x: connector.midX - width / 2, y: connector.minY - height / 2, width: width, height: height)
        let bottom = CGRect(x: connector.midX - width / 2, y: connector.maxY - height / 2, width: width, height: height)
        return (top, bottom)
    }
}
