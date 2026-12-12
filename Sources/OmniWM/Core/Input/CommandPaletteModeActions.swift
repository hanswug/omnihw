// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
import OmniWMAutomation
import OmniWMIPC

extension IPCCommandPaletteMode {
    func actionDisplayName() -> String {
        switch self {
        case .commands: "Command Palette: Commands"
        }
    }

    func actionSpec() -> ActionSpec {
        let keywords: [String] = switch self {
        case .commands: ["palette", "commands"]
        }
        return ActionCatalog.action(
            id: "openCommandPalette." + rawValue,
            command: .openCommandPaletteMode(self),
            category: .focus,
            binding: .unassigned,
            keywords: keywords
        )
    }
}
