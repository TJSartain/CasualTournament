//
//  AppColors.swift
//  Casual Tournament
//

import SwiftUI

enum AppColors {
    static let accent = Color(hex: "00F9C9")            // ltTeal — nav tint, winner bracket line
    static let optionalLine = Color(.darkGray)          // dashed "optional game" bracket line
    static let renameAction = Color(hex: "07295C")      // Marine — leading swipe action
    static let deleteAction = Color(hex: "C8050A")      // Scarlet — trailing swipe action
    static let fallbackTeamTop = Color(hex: "32ACF7")   // ltBlue — used when the color pool is empty
    static let fallbackTeamBottom = Color(hex: "055188") // dkBlue
    static let background = Color.black
}
