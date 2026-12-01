//
//  BracketStyle.swift
//  Casual Tournament
//

import SwiftUI

/// All visual knobs for a drawn bracket — slot sizing/spacing and line colors.
/// Defaults produce a reasonable bracket with no configuration at all.
struct BracketStyle: Equatable {
    var slotWidth: CGFloat = 160
    var slotHeight: CGFloat = 44
    var verticalSpacing: CGFloat = 24
    var horizontalSpacing: CGFloat = 80
    var slotBackgroundColor: Color = .blue.opacity(0.15)
    var lineColor: Color = .white
    var lineWidth: CGFloat = 2
    var cornerRadius: CGFloat = 4
    var canvasMargin: CGFloat = 40
}
