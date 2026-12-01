//
//  CasualTournamentTests.swift
//  CasualTournamentTests
//
//  Created by Troy Sartain on 11/30/26.
//  Copyright © 2026 iTrinity, Inc. All rights reserved.
//

import Testing
@testable import Casual_Tournament

struct CasualTournamentTests {

    @Test func appVersionIncludesBuildNumber() {
        #expect(AppVersion.full == "\(AppVersion.current) (\(AppVersion.build))")
    }

}
