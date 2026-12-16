// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Carbon
import Foundation
import OmniWMAutomation
import OmniWMIPC

extension IPCWindowStateCommand {
    func actionDisplayName() -> String {
        switch self {
        case .toggleFloating: "Toggle Focused Window Floating"
        case .close: "Close Focused Window"
        case .sizeAndCenterFloating: "Size and Center Floating Window"
        case .centerFloating: "Center Floating Window"
        case .centerFloatingAtBottom: "Center Floating Window at Bottom"
        }
    }

    private var floatingPlacementActionID: String {
        switch self {
        case .sizeAndCenterFloating: "sizeAndCenterFloatingWindow"
        case .centerFloatingAtBottom: "centerFloatingWindowAtBottom"
        default: "centerFloatingWindow"
        }
    }

    func actionSpec() -> ActionSpec {
        let id: String
        let binding: KeyBinding
        let keywords: [String]
        let category: HotkeyCategory
        switch self {
        case .toggleFloating:
            id = "toggleFocusedWindowFloating"
            binding = .unassigned
            keywords = ["float", "floating"]
            category = .layout
        case .close:
            id = "closeFocusedWindow"
            binding = .unassigned
            keywords = ["close", "quit", "window"]
            category = .focus
        case .sizeAndCenterFloating,
             .centerFloating,
             .centerFloatingAtBottom:
            id = floatingPlacementActionID
            binding = .unassigned
            keywords = ["center", "centre", "float", "floating", "size", "reasonable", "bottom", "padding"]
            category = .layout
        }
        return ActionCatalog.action(
            id: id,
            command: .windowState(self),
            category: category,
            binding: binding,
            keywords: keywords
        )
    }
}
