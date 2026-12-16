// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import OmniWMAutomation

extension IPCFocusFeedbackMode {
    var displayName: String {
        switch self {
        case .border: "Border"
        case .dim: "Dim"
        case .off: "Off"
        }
    }
}

extension IPCInactiveDimmingCommand {
    func actionDisplayName() -> String {
        switch self {
        case .cycleFocusFeedback: "Cycle Focus Feedback"
        case let .setFocusFeedback(mode): "Set Focus Feedback to \(mode.displayName)"
        case .setDarkModeStrength: "Set Dim Inactive Windows Strength in Dark Mode"
        case .setLightModeStrength: "Set Dim Inactive Windows Strength in Light Mode"
        }
    }
}
