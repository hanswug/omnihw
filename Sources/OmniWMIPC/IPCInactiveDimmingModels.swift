// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import OmniWMAutomation

public struct IPCInactiveDimmingQueryResult: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let darkModeStrength: Double
    public let lightModeStrength: Double

    public init(enabled: Bool, darkModeStrength: Double, lightModeStrength: Double) {
        self.enabled = enabled
        self.darkModeStrength = darkModeStrength
        self.lightModeStrength = lightModeStrength
    }
}
