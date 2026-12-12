// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

struct LauncherLaunchRequest: Sendable {
    let executable: String
    let arguments: [String]
    let directory: String
    let environment: [String: String]
}

struct LauncherFailure: LocalizedError, Sendable {
    let message: String
    init(_ message: String) {
        self.message = message
    }

    var errorDescription: String? {
        message
    }
}
