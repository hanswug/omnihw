// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Carbon

@MainActor
extension CommandPaletteController {
    func handleKeyDown(_ event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.shift, .command, .control, .option])
        let action = shortcuts.paletteAction(keyCode: event.keyCode, modifiers: modifiers, mode: selectedMode)
        if action != nil || Self.isEditingKey(event.keyCode),
           let inputClient = presentation.panel?.firstResponder as? NSTextInputClient,
           inputClient.hasMarkedText()
        {
            return false
        }
        if let action, handlePaletteShortcut(action) { return true }
        guard modifiers.isEmpty else { return false }
        return handleBareKey(event.keyCode)
    }

    private static func isEditingKey(_ keyCode: UInt16) -> Bool {
        switch Int(keyCode) {
        case kVK_Return,
             kVK_ANSI_KeypadEnter,
             kVK_Tab,
             kVK_Space,
             kVK_Delete,
             kVK_Escape,
             kVK_LeftArrow,
             kVK_RightArrow,
             kVK_DownArrow,
             kVK_UpArrow:
            true
        default: false
        }
    }

    private func handlePaletteShortcut(_ action: PaletteShortcut) -> Bool {
        switch action {
        case .nextResult,
             .previousResult:
            moveSelection(by: action == .nextResult ? 1 : -1)
        case let .mode(mode):
            guard isModeAvailable(mode) else { return false }
            selectedMode = mode
        }
        return true
    }

    private func handleBareKey(_ keyCode: UInt16) -> Bool {
        switch Int(keyCode) {
        case kVK_Escape:
            dismiss(reason: .cancel)
        case kVK_UpArrow:
            moveSelection(by: -1)
        case kVK_DownArrow:
            moveSelection(by: 1)
        case kVK_Return,
             kVK_ANSI_KeypadEnter:
            selectCurrent(trigger: .primary)
        default:
            return false
        }
        return true
    }

    func refreshPaletteShortcutsIfVisible() {
        guard isVisible, let wmController else { return }
        if updatePaletteShortcuts(for: wmController) { publishShellData() }
    }

    @discardableResult
    func updatePaletteShortcuts(for wmController: WMController) -> Bool {
        let next = environment.presentationShortcuts(wmController)
        wmController.hotkeys.setPaletteShortcutChords(next.paletteChords)
        guard shortcuts != next else { return false }
        shortcuts = next
        shellHeaderCache = nil
        return true
    }
}
