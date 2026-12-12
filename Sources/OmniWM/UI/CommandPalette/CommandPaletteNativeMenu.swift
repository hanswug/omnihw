// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

@MainActor
final class CommandPaletteNativeMenu: NSObject {
    enum Action: Equatable {
        case mode(CommandPaletteMode)
    }

    enum Item: Equatable {
        case action(String, Action, enabled: Bool = true, checked: Bool = false)
        case separator
    }

    private var actions: [Action] = []
    private var selectedAction: Action?
    private var activeMenu: NSMenu?
    private var revision = 0

    var isTracking: Bool {
        activeMenu != nil
    }

    func present(_ items: [Item], at anchor: ShellAnchor, in view: NSView) -> Action? {
        guard activeMenu == nil, !items.isEmpty, let location = Self.location(for: anchor, in: view) else {
            return nil
        }
        let request = revision
        selectedAction = nil
        let menu = makeMenu(items)
        activeMenu = menu
        defer {
            activeMenu = nil
            selectedAction = nil
            actions.removeAll(keepingCapacity: true)
        }
        menu.popUp(positioning: nil, at: location, in: view)
        return request == revision ? selectedAction : nil
    }

    func cancel() {
        revision &+= 1
        selectedAction = nil
        activeMenu?.cancelTracking()
    }

    static func location(for anchor: ShellAnchor, in view: NSView) -> CGPoint? {
        guard let window = view.window else { return nil }
        let rect = view.convert(window.convertFromScreen(anchor.frame), from: nil)
        return CGPoint(x: rect.minX, y: view.isFlipped ? rect.maxY : rect.minY)
    }

    func makeMenu(_ items: [Item]) -> NSMenu {
        actions.removeAll(keepingCapacity: true)
        actions.reserveCapacity(items.count)
        let menu = NSMenu()
        menu.autoenablesItems = false
        for item in items {
            switch item {
            case let .action(title, action, enabled, checked):
                let entry = NSMenuItem(title: title, action: #selector(select(_:)), keyEquivalent: "")
                entry.target = self
                entry.tag = actions.count
                entry.isEnabled = enabled
                entry.state = checked ? .on : .off
                actions.append(action)
                menu.addItem(entry)
            case .separator:
                menu.addItem(.separator())
            }
        }
        return menu
    }

    static func modes(
        selected: CommandPaletteMode, enabledModes: [CommandPaletteMode] = CommandPaletteMode.allCases,
        shortcuts: PresentationShortcuts = .defaults
    ) -> [Item] {
        enabledModes.map { mode in
            let hint = CommandPalettePresentation.modeHint(for: mode, shortcuts: shortcuts)
            let title = hint.shortcut.isEmpty ? hint.title : "\(hint.title)  \(hint.shortcut)"
            return Item.action(title, .mode(mode), checked: mode == selected)
        }
    }

    @objc private func select(_ sender: NSMenuItem) {
        guard sender.menu === activeMenu, sender.isEnabled, actions.indices.contains(sender.tag) else { return }
        selectedAction = actions[sender.tag]
    }
}
