// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

@MainActor
extension CommandPaletteController {
    func selectCurrent(trigger: CommandPaletteSelectionTrigger = .primary) {
        guard isExpanded else {
            expandResults()
            return
        }
        guard let action = resolvedSelectionAction(for: trigger) else { return }
        performSelected(action)
    }

    private func performSelected(_ action: CommandPaletteActionExecutor.Action) {
        if case .command(_, .openCommandPalette, _) = action {
            dismiss(reason: .cancel)
            return
        }
        if case let .command(_, .openCommandPaletteMode(mode), _) = action {
            let mode = CommandPaletteMode(ipc: mode)
            guard mode != selectedMode else { return }
            searchText = ""
            selectedMode = mode
            return
        }
        dismiss(reason: .selection)
        actionExecutor.perform(action)
    }

    func moveSelection(by delta: Int) {
        expandResults()
        let selectionList = currentSelectionList()
        guard !selectionList.isEmpty else { return }

        let currentIndex: Int = if let selectedItemID,
                                   let idx = selectionList.firstIndex(of: selectedItemID)
        {
            idx
        } else {
            0
        }

        let newIndex = (currentIndex + delta + selectionList.count) % selectionList.count
        selectedItemID = selectionList[newIndex]
        selectionScrollRequest &+= 1
    }
}
