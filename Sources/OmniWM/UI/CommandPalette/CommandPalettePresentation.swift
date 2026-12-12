// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

enum CommandPalettePresentation {
    struct InlineHint: Equatable {
        let title: String
        let shortcut: String
    }

    static func searchPlaceholder(for mode: CommandPaletteMode) -> String {
        switch mode {
        case .commands: "Search OmniHW commands..."
        }
    }

    static func modeHint(for mode: CommandPaletteMode, shortcuts: PresentationShortcuts = .defaults) -> InlineHint {
        InlineHint(title: mode.localizedDisplayName, shortcut: shortcuts.paletteLabel(for: .mode(mode)))
    }
}

extension CommandPaletteMode {
    var localizedDisplayName: String {
        switch self {
        case .commands: "Commands"
        }
    }
}
