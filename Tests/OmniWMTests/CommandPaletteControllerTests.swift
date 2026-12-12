// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import ApplicationServices
import Carbon
@testable import OmniWM
import XCTest

@MainActor
final class CommandPaletteControllerTests: XCTestCase {
    func testModeHintsKeepDirectShortcutsVisible() throws {
        for mode in CommandPaletteMode.allCases {
            let chord = try CommandPaletteTestShortcuts.chord(.mode(mode))
            XCTAssertEqual(
                CommandPalettePresentation.modeHint(for: mode),
                .init(title: mode.localizedDisplayName, shortcut: chord.displayString)
            )
        }
    }

    func testKeyboardLayoutChangeWhilePaletteIsOpenMovesReservedLetterChords() throws {
        let commandY = try CommandPaletteTestShortcuts.chord(.nextResult)
        let commandZ = KeyBinding(keyCode: UInt32(kVK_ANSI_Z), modifiers: commandY.modifiers)
        let previewLetter = KeyboardLayoutKeyCode.letter("n")
        let otherLetter = KeyboardLayoutKeyCode.letter("z")
        let fixture = CommandPaletteFocusFixture { environment in
            environment.presentationShortcuts = { $0.presentationShortcuts() }
        }
        defer { fixture.cleanup() }
        let controller = fixture.controller
        controller.commandPaletteController = fixture.palette
        controller.presentationShortcutLayoutDidChange([
            UInt16(commandY.keyCode): previewLetter,
            UInt16(commandZ.keyCode): otherLetter
        ])
        let initial = controller.presentationShortcuts()
        _ = try fixture.show()
        let hotkeys = controller.hotkeys
        XCTAssertTrue(hotkeys.yieldsToPalette(commandY))
        XCTAssertFalse(hotkeys.yieldsToPalette(commandZ))

        controller.presentationShortcutLayoutDidChange([
            UInt16(commandY.keyCode): otherLetter,
            UInt16(commandZ.keyCode): previewLetter
        ])
        XCTAssertNotEqual(controller.presentationShortcuts(), initial)

        XCTAssertFalse(hotkeys.yieldsToPalette(commandY))
        XCTAssertTrue(hotkeys.yieldsToPalette(commandZ))

        fixture.palette.dismiss(reason: .selection)
        XCTAssertFalse(hotkeys.yieldsToPalette(commandZ))
    }
}
