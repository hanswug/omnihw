// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

extension CommandPaletteController {
    func presentShellMenu(_ target: String, at anchor: ShellAnchor, in view: NSView) {
        let items = shellMenuItems(for: target)
        guard !items.isEmpty else { return }
        guard let action = nativeMenu.present(items, at: anchor, in: view) else { return }
        performShellMenuAction(action, target: target)
    }

    func shellMenuItems(for target: String) -> [CommandPaletteNativeMenu.Item] {
        guard isVisible, target == "modes", isExpanded else { return [] }
        return CommandPaletteNativeMenu.modes(selected: selectedMode, enabledModes: enabledModes, shortcuts: shortcuts)
    }

    @discardableResult
    func performShellMenuAction(_ action: CommandPaletteNativeMenu.Action, target: String) -> Bool {
        let available = shellMenuItems(for: target).contains { item in
            guard case let .action(_, candidate, enabled, _) = item else { return false }
            return candidate == action && enabled
        }
        guard available else { return false }
        switch action {
        case let .mode(mode):
            selectMode(mode)
        }
        return true
    }
}
