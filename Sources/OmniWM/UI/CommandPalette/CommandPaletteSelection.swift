// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

enum CommandPaletteFilteredItems {
    case commands([CommandPaletteCommandItem])
}

extension CommandPaletteController {
    var filteredCommandItems: [CommandPaletteCommandItem] {
        guard case let .commands(items) = filteredItems else { return [] }
        return items
    }

    var enabledModes: [CommandPaletteMode] {
        CommandPaletteMode.allCases
    }

    func beginFocusSession(wmController: WMController, requestedMode: CommandPaletteMode?) -> CommandPaletteMode? {
        self.wmController = wmController
        focusSession.begin(wmController: wmController)
        return requestedMode ?? .commands
    }

    func isModeAvailable(_ mode: CommandPaletteMode) -> Bool {
        CommandPaletteMode.allCases.contains(mode)
    }

    func selectMode(_ mode: CommandPaletteMode) {
        selectedMode = mode
        expandResults()
    }

    func resolvedSelectionAction(
        for _: CommandPaletteSelectionTrigger
    ) -> CommandPaletteActionExecutor.Action? {
        guard case let .command(id)? = selectedItemID,
              filteredCommandItems.contains(where: { $0.id == id })
        else {
            return nil
        }
        return commandSelectionAction(id)
    }

    private func commandSelectionAction(_ id: String) -> CommandPaletteActionExecutor.Action? {
        guard let wmController,
              let item = commandItems.first(where: { $0.id == id }),
              item.isLayoutCompatible
        else {
            return nil
        }
        let target = [.openSettings, .openWelcome, .openCommunity].contains(item.spec.command) ? nil : focusSession
            .restoreFocusTarget
        return .command(wmController, item.spec.command, target)
    }

    func currentSelectionList() -> [CommandPaletteSelectionID] {
        filteredCommandItems.filter(\.isLayoutCompatible).map { CommandPaletteSelectionID.command($0.id) }
    }

    func updateSelectionAfterFilterChange() {
        let selectionList = currentSelectionList()
        updateShellSelectionIndex(selectionList)
        if selectionList.isEmpty {
            selectedItemID = nil
            return
        }
        if let selectedItemID, !selectionList.contains(selectedItemID) {
            self.selectedItemID = selectionList.first
        } else if selectedItemID == nil {
            selectedItemID = selectionList.first
        }
    }
}
