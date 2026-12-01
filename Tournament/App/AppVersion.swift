//
//  AppVersion.swift
//  Casual Tournament
//

import Foundation

enum AppVersion {
    static let current = "2.0.0"
    static let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
    static let full = "\(current) (\(build))"
}
