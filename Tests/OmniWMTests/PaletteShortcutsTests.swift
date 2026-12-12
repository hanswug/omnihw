// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Carbon
@testable import OmniWM
import XCTest

final class PaletteShortcutsTests: XCTestCase {
    private let defaults = HotkeyBindingRegistry.defaults()

    private func spec(_ command: HotkeyCommand) throws -> ActionSpec {
        try XCTUnwrap(ActionCatalog.spec(for: command))
    }

    private func action(
        for chord: KeyBinding, in shortcuts: PresentationShortcuts = .defaults, mode: CommandPaletteMode?
    ) -> PaletteShortcut? {
        shortcuts.paletteAction(
            keyCode: UInt16(chord.keyCode),
            modifiers: NSEvent
                .ModifierFlags(rawValue: UInt(ModifierFlagMask.independentFlags(carbon: chord.modifiers))),
            mode: mode
        )
    }

    func testShippedLetterShortcutsFollowTypedLettersButExplicitChordsStayPhysical() throws {
        let typedBy: [(PaletteShortcut, Unicode.Scalar, Int, CommandPaletteMode)] = [
            (.nextResult, "n", kVK_ANSI_F, .commands), (.previousResult, "p", kVK_ANSI_G, .commands)
        ]
        for (shortcut, letter, movedKey, mode) in typedBy {
            let command = HotkeyCommand.paletteShortcut(shortcut)
            let definition = try spec(command)
            let original = definition.defaultBinding
            let moved = KeyBinding(keyCode: UInt32(movedKey), modifiers: original.modifiers)
            let layout = [
                UInt16(movedKey): KeyboardLayoutKeyCode.letter(letter),
                UInt16(original.keyCode): KeyboardLayoutKeyCode.letter("a")
            ]
            let resolved = PresentationShortcuts(bindings: defaults, layout: layout)
            XCTAssertEqual(action(for: moved, in: resolved, mode: mode), shortcut)
            XCTAssertNil(action(for: original, in: resolved, mode: mode))
            XCTAssertTrue(resolved.paletteChords.contains(moved))
            XCTAssertEqual(resolved.paletteLabel(for: shortcut), original.displayString)
            XCTAssertEqual(action(for: original, mode: mode), shortcut)

            let bindings = defaults.map { row in
                row.command == command ? HotkeyBinding(id: row.id, command: command, binding: original) : row
            }
            let recorded = PresentationShortcuts(bindings: bindings, layout: layout)
            XCTAssertEqual(action(for: original, in: recorded, mode: mode), shortcut)
            XCTAssertNil(action(for: moved, in: recorded, mode: mode))
        }
    }

    func testAmbiguousLocalChordIsInactiveAndReportsTheConflict() throws {
        let first = HotkeyCommand.paletteShortcut(.nextResult)
        let second = HotkeyCommand.paletteShortcut(.previousResult)
        let chord = try spec(first).defaultBinding
        let bindings = defaults.map { row in
            row.command == second ? HotkeyBinding(id: row.id, command: second, binding: chord) : row
        }
        let shortcuts = PresentationShortcuts(bindings: bindings)
        XCTAssertNil(action(for: chord, in: shortcuts, mode: .commands))
        XCTAssertFalse(shortcuts.paletteChords.contains(chord))
        let other = try XCTUnwrap(bindings.first { $0.command == second })
        XCTAssertFalse(shortcuts.notes(for: other, globalBindings: []).isEmpty)
        XCTAssertEqual(
            PresentationShortcuts.overlappingLocals(
                for: other.binding,
                command: other.command,
                in: bindings,
                layout: [:]
            ).map(\.command),
            [first]
        )
    }

    func testGlobalAndLocalOverlapWarnsButNeverRegistersTheLocalAction() throws {
        let local = try spec(.paletteShortcut(.nextResult))
        let chord = local.defaultBinding.settingSide(.right)
        let global = HotkeyBinding(id: "fixture.global", command: .focus(.right), binding: chord)
        let bindings = defaults.filter { $0.id == local.id } + [global]
        let plan = HotkeyCenter.registrationPlan(for: bindings)
        XCTAssertEqual(plan.sideSpecificRegistrations.map(\.command), [global.command])
        XCTAssertTrue(plan.registrations.isEmpty)
        XCTAssertNil(local.ipcCommandName)
        XCTAssertFalse(PresentationShortcuts.defaults.notes(for: global, globalBindings: []).isEmpty)
    }
}
