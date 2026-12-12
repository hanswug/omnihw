// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import ApplicationServices
import Carbon
import Observation

struct CommandPaletteCommandItem: Identifiable {
    let spec: ActionSpec
    let shortcut: String
    let hasShortcut: Bool
    let shortcutSearchTerms: [String]
    let isLayoutCompatible: Bool

    var id: String {
        spec.id
    }
}

struct CommandPaletteAppSnapshot: Equatable {
    let processIdentifier: pid_t
    let bundleIdentifier: String?
    let localizedName: String?
    let isTerminated: Bool

    init(
        processIdentifier: pid_t,
        bundleIdentifier: String?,
        localizedName: String?,
        isTerminated: Bool
    ) {
        self.processIdentifier = processIdentifier
        self.bundleIdentifier = bundleIdentifier
        self.localizedName = localizedName
        self.isTerminated = isTerminated
    }

    init(app: NSRunningApplication) {
        processIdentifier = app.processIdentifier
        bundleIdentifier = app.bundleIdentifier
        localizedName = app.localizedName
        isTerminated = app.isTerminated
    }
}

struct CommandPaletteFocusTarget {
    let app: CommandPaletteAppSnapshot
    let focusedWindow: AXUIElement?
    let focusedWindowID: CGWindowID?
}

enum CommandPaletteSelectionID: Hashable {
    case command(String)
}

enum CommandPaletteSelectionTrigger: Equatable {
    case primary
}
