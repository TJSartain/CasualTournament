//
//  HomeViewModel.swift
//  Casual Tournament
//

import Foundation

@Observable
@MainActor
final class HomeViewModel {
    let appName: String
    let versionText: String

    init(appName: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Casual Tournament") {
        self.appName = appName
        self.versionText = "Version \(AppVersion.current)"
    }
}
