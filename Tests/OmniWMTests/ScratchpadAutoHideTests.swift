// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class ScratchpadAutoHideTests: XCTestCase {
    func testAutoHideDefaultsOffAndRoundTripsThroughTheSettingsFile() throws {
        let settings = makeSettingsStore()
        XCTAssertFalse(settings.scratchpadAutoHide)
        settings.scratchpadAutoHide = true

        let data = try SettingsLuauDocument.initialSource(settings.toExport())
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("autoHide = true"))

        settings.scratchpadAutoHide = false
        settings.applyExport(try SettingsLuauDocument(data).export)
        XCTAssertTrue(settings.scratchpadAutoHide)
        XCTAssertTrue(settings.toExport().scratchpads.autoHide)

        let canonical = String(decoding: try SettingsLuauDocument.initialSource(.defaults()), as: UTF8.self)
        var lines = canonical.components(separatedBy: "\n")
        let block = try XCTUnwrap(lines.firstIndex { $0.trimmingCharacters(in: .whitespaces) == "scratchpads = {" })
        let line = try XCTUnwrap(
            lines[block...].firstIndex { $0.trimmingCharacters(in: .whitespaces).hasPrefix("autoHide = ") }
        )
        lines.remove(at: line)
        let result = try SettingsLuauDocument(Data(lines.joined(separator: "\n").utf8))
        XCTAssertFalse(result.export.scratchpads.autoHide)
    }

    func testFocusOutsideTheScratchpadsHidesTheRevealedSlot() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.scratchpadAutoHide = true
        XCTAssertTrue(fixture.manager.setManagedFocus(fixture.outside, in: fixture.workspace))

        XCTAssertEqual(fixture.controller.scratchpadAutoHideTarget(afterFocusOf: fixture.outside), fixture.slot)
        fixture.controller.autoHideRevealedScratchpad(afterFocusOf: fixture.outside)

        XCTAssertNil(fixture.manager.revealedScratchpadIndex())
    }

    func testFocusOnAScratchpadMemberKeepsTheSlotShown() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.scratchpadAutoHide = true
        XCTAssertTrue(fixture.manager.setManagedFocus(fixture.member, in: fixture.workspace))

        XCTAssertNil(fixture.controller.scratchpadAutoHideTarget(afterFocusOf: fixture.member))
        fixture.controller.autoHideRevealedScratchpad(afterFocusOf: fixture.member)

        XCTAssertEqual(fixture.manager.revealedScratchpadIndex(), fixture.slot)
    }

    func testAutoHideOffKeepsTheSlotShown() throws {
        let fixture = try makeFixture()
        XCTAssertFalse(fixture.controller.settings.scratchpadAutoHide)
        XCTAssertTrue(fixture.manager.setManagedFocus(fixture.outside, in: fixture.workspace))

        XCTAssertNil(fixture.controller.scratchpadAutoHideTarget(afterFocusOf: fixture.outside))
        fixture.controller.autoHideRevealedScratchpad(afterFocusOf: fixture.outside)

        XCTAssertEqual(fixture.manager.revealedScratchpadIndex(), fixture.slot)
    }

    func testAStaleFocusIsIgnored() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.scratchpadAutoHide = true
        XCTAssertTrue(fixture.manager.setManagedFocus(fixture.member, in: fixture.workspace))

        fixture.controller.autoHideRevealedScratchpad(afterFocusOf: fixture.outside)

        XCTAssertEqual(fixture.manager.revealedScratchpadIndex(), fixture.slot)
    }

    @MainActor
    private struct Fixture {
        let controller: WMController
        let workspace: WorkspaceDescriptor.ID
        let member: WindowToken
        let outside: WindowToken
        let slot: ScratchpadIndex

        var manager: WorkspaceManager {
            controller.workspaceManager
        }
    }

    private func makeFixture() throws -> Fixture {
        let controller = InputControllerTestSupport.controller(for: self)
        controller.layoutRefreshController.suspendForLockScreen()
        let manager = controller.workspaceManager
        let monitor = try XCTUnwrap(manager.monitors.first)
        let workspace = try XCTUnwrap(controller.activeWorkspace()).id
        _ = manager.setActiveWorkspace(workspace, on: monitor.id)
        let member = addWindow(to: manager, workspace: workspace, id: 73_101, mode: .floating)
        let outside = addWindow(to: manager, workspace: workspace, id: 73_102, mode: .tiling)
        XCTAssertTrue(manager.setScratchpadMembership(member, to: 1))
        let slot = try XCTUnwrap(manager.scratchpadIndex(for: member))
        XCTAssertTrue(manager.setRevealedScratchpad(slot))
        return Fixture(controller: controller, workspace: workspace, member: member, outside: outside, slot: slot)
    }

    private func addWindow(
        to manager: WorkspaceManager,
        workspace: WorkspaceDescriptor.ID,
        id: Int,
        mode: TrackedWindowMode
    ) -> WindowToken {
        let pid = pid_t(905_000 + id)
        return manager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: id),
            pid: pid,
            windowId: id,
            to: workspace,
            mode: mode
        )
    }

    private func makeSettingsStore() -> SettingsStore {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMScratchpadAutoHideTests-\(UUID().uuidString)", isDirectory: true)
        return SettingsStore(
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
