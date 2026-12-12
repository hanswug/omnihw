// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import ApplicationServices
import Carbon
import Observation

@MainActor
enum CommandPaletteSearch {
    private static let unassignedShortcut = "Unassigned"
    private static let noShortcut = "No shortcut"
    private static let hiddenSearchTerms = ActionCatalog.uniqueTerms([
        "hidden".lowercased(),
        "hidden"
    ])
    private static let commandCategoryOrder = Dictionary(
        uniqueKeysWithValues: HotkeyCategory.allCases.enumerated().map { ($0.element, $0.offset) }
    )

    static func filterCommandItems(
        _ items: [CommandPaletteCommandItem],
        query rawQuery: String
    ) -> [CommandPaletteCommandItem] {
        let query = ActionCatalog.normalizedSearchTerm(rawQuery)
        if query.isEmpty {
            return items.sorted(by: commandCatalogOrder)
        }

        return items.compactMap { item -> (CommandPaletteCommandItem, Int)? in
            commandSearchRank(item, query: query).map { (item, $0) }
        }
        .sorted { lhs, rhs in
            lhs.1 == rhs.1 ? commandTitleOrder(lhs.0, rhs.0) : lhs.1 < rhs.1
        }
        .map(\.0)
    }

    static func observeCommandItems(
        from wmController: WMController, update: @escaping @MainActor ([CommandPaletteCommandItem]) -> Void
    ) {
        update(buildCommandItems(from: wmController))
        wmController.configScript?.onCommandsChanged = { [weak wmController] in
            guard let wmController else { return }
            update(buildCommandItems(from: wmController))
        }
    }

    static func buildCommandItems(from wmController: WMController) -> [CommandPaletteCommandItem] {
        let layoutType = wmController.activeWorkspace().map {
            wmController.settings.workspaces.layoutType(for: $0.name)
        } ?? .niri
        let triggersByID = Dictionary(
            wmController.settings.hotkeyBindings.map { ($0.id, $0.binding) },
            uniquingKeysWith: { first, _ in first }
        )

        let apps = wmController.shellAppCatalog.definitions.values.filter { $0.id != ShellAppWindowManager.exampleID }
        let appSpecs = apps.flatMap { app in
            [false, true].compactMap { ActionCatalog.shellAppSpec(appID: app.id, title: app.title, newWindow: $0) }
        }
        var specs = ActionCatalog.allSpecs() + appSpecs
        for command in wmController.configScript?.acceptedCommands ?? [] {
            specs.append(command.paletteSpec)
        }
        return specs.filter {
            !$0.command.isPresentationLocal && wmController.settings.isCommandFeatureEnabled($0.command)
        }.map { spec in
            let trigger = spec.visibility == .unassignable ? nil : triggersByID[spec.id]
            let hasShortcut = trigger?.isUnassigned == false
            let shortcut = if spec.visibility == .unassignable {
                noShortcut
            } else if let trigger, hasShortcut {
                trigger.displayString
            } else {
                unassignedShortcut
            }
            let canonicalShortcut = if spec.visibility == .unassignable {
                "No shortcut"
            } else if hasShortcut {
                trigger?.humanReadableString ?? shortcut
            } else {
                "Unassigned"
            }
            return CommandPaletteCommandItem(
                spec: spec,
                shortcut: shortcut,
                hasShortcut: hasShortcut,
                shortcutSearchTerms: ActionCatalog.uniqueTerms([
                    shortcut,
                    canonicalShortcut
                ]).map(ActionCatalog.normalizedSearchTerm),
                isLayoutCompatible: CommandHandler.isLayoutCompatible(
                    spec.layoutCompatibility,
                    with: layoutType
                )
            )
        }
        .sorted(by: commandCatalogOrder)
    }

    private static func commandSearchRank(_ item: CommandPaletteCommandItem, query: String) -> Int? {
        let keys = ActionCatalog.searchKeys(for: item.spec)
        if keys.title.hasPrefix(query) { return 0 }
        if keys.title.contains(query) { return 1 }
        for term in keys.terms where term.contains(query) { return 2 }
        for term in keys.categoryTerms where term.contains(query) { return 3 }
        for term in keys.layoutTerms where term.contains(query) { return 4 }
        for term in item.shortcutSearchTerms where term.contains(query) { return 5 }
        return nil
    }

    private static func commandCatalogOrder(_ lhs: CommandPaletteCommandItem, _ rhs: CommandPaletteCommandItem)
        -> Bool
    {
        let leftCategory = commandCategoryOrder[lhs.spec.category] ?? .max
        let rightCategory = commandCategoryOrder[rhs.spec.category] ?? .max
        return leftCategory == rightCategory ? commandTitleOrder(lhs, rhs) : leftCategory < rightCategory
    }

    private static func commandTitleOrder(_ lhs: CommandPaletteCommandItem, _ rhs: CommandPaletteCommandItem)
        -> Bool
    {
        let titleOrder = lhs.spec.title.localizedStandardCompare(rhs.spec.title)
        return titleOrder == .orderedSame ? lhs.id < rhs.id : titleOrder == .orderedAscending
    }
}

extension ConfigScriptNamedCommand {
    fileprivate var paletteSpec: ActionSpec {
        ActionSpec(
            id: "scriptCommand." + name, command: .configFunction(function), title: name,
            keywords: [], category: .script, visibility: .unassignable, layoutCompatibility: .shared,
            defaultBinding: .unassigned, ipcCommandName: nil
        )
    }
}
