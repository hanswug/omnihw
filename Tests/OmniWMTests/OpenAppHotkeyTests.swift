// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Carbon
@testable import OmniWM
import XCTest

@MainActor
final class OpenAppHotkeyTests: XCTestCase {
    private let chord = HotkeyTrigger.chord(KeyBinding(keyCode: UInt32(kVK_ANSI_F), modifiers: UInt32(optionKey)))
    private let finderURL = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")

    func testOpenAppActionsResolveFromBundleIdentifier() throws {
        let bundleID = try finderBundleID()
        let actionID = ActionCatalog.openAppPrefix + bundleID
        let command = HotkeyCommand.openApp(bundleID)
        let spec = try XCTUnwrap(ActionCatalog.spec(for: actionID))
        XCTAssertEqual(spec.command, command)
        XCTAssertEqual(spec.title, "Open \(FileManager.default.displayName(atPath: finderURL.path))")
        XCTAssertEqual(spec.defaultBinding, .unassigned)
        XCTAssertNil(spec.ipcCommandName)
        XCTAssertEqual(command.layoutCompatibility, .shared)
        XCTAssertEqual(ActionCatalog.layoutCompatibility(for: command), .shared)
        XCTAssertEqual(ActionCatalog.spec(for: command), spec)
        XCTAssertEqual(ActionCatalog.openAppBundleID(for: actionID), bundleID)
        for id in [ActionCatalog.openAppPrefix, ActionCatalog.openAppPrefix + "two words", bundleID] {
            XCTAssertNil(ActionCatalog.openAppBundleID(for: id), id)
            XCTAssertNil(ActionCatalog.spec(for: id), id)
        }
        let resolved = try HotkeyBindingRegistry.resolve([PersistedHotkeyBinding(id: actionID, trigger: chord)])
        XCTAssertEqual(resolved.first { $0.id == actionID }?.binding, chord)
    }

    func testOpenAppHotkeyReturnsNotFoundForMissingApplication() {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let missingBundleID = "org.omniwm.tests.absent.\(UUID().uuidString)"
        let controller = makeController(root)

        XCTAssertEqual(
            controller.commandHandler.handleHotkeyInvocation(HotkeyInvocation(command: .openApp(missingBundleID))),
            .notFound
        )
    }

    private func finderBundleID() throws -> String {
        try XCTUnwrap(Bundle(url: finderURL)?.bundleIdentifier)
    }

    private func temporaryRoot() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    }

    private func makeController(
        _ root: URL,
        environment: CommandPaletteEnvironment = CommandPaletteEnvironment()
    ) -> WMController {
        let controller = WMController(
            settings: makeSettings(root),
            diagnosticsDirectory: root.appendingPathComponent("diagnostics"),
            windowFocusOperations: WindowFocusOperations(
                activateApp: { _ in },
                focusSpecificWindow: { _, _, _ in },
                raiseWindow: { _ in }
            )
        )
        controller.commandPaletteController = CommandPaletteController(
            motionPolicy: MotionPolicy(animationsEnabled: false),
            environment: environment
        )
        return controller
    }

    private func makeSettings(_ root: URL) -> SettingsStore {
        SettingsStore(
            persistence: SettingsFilePersistence(
                directory: root.appendingPathComponent("config", isDirectory: true),
                startWatching: false,
                deferSaves: false
            ),
            runtimeState: RuntimeStateStore(
                directory: root.appendingPathComponent("state", isDirectory: true),
                deferSaves: false
            ),
            autosaveEnabled: false
        )
    }
}
