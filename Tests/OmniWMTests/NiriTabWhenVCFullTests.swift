// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriTabWhenVCFullTests: XCTestCase {
    private typealias Fixture = NiriInitialPlacementFixture

    private let visibleCount = 2

    func testAtTheCountANewWindowBecomesATabInTheFocusedColumn() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        let first = try await admitColumns(visibleCount, in: fixture)
        let columns = fixture.engine.columns(in: fixture.source).map(\.id)
        try fixture.focus(first)

        let incoming = fixture.window()
        await fixture.admit(incoming)
        _ = try fixture.plan()

        XCTAssertEqual(fixture.engine.columns(in: fixture.source).map(\.id), columns)
        try assertTab(incoming, after: first, in: fixture)
    }

    func testBelowTheCountANewWindowGetsItsOwnColumnAtTheEnd() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        let first = try await admitColumns(visibleCount - 1, in: fixture)
        try fixture.focus(first)

        let incoming = fixture.window()
        await fixture.admit(incoming)
        _ = try fixture.plan()

        try fixture.assertOwnColumn(incoming, displayMode: .normal)
        XCTAssertTrue(fixture.engine.columns(in: fixture.source).last === (try fixture.column(incoming)))
    }

    func testOffANewWindowAtTheCountGetsItsOwnColumnAtTheEnd() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        fixture.controller.settings.niri.tabWhenVCFull = false
        let first = try await admitColumns(visibleCount, in: fixture)
        try fixture.focus(first)

        let incoming = fixture.window()
        await fixture.admit(incoming)
        _ = try fixture.plan()

        try fixture.assertOwnColumn(incoming, displayMode: .normal)
        XCTAssertTrue(fixture.engine.columns(in: fixture.source).last === (try fixture.column(incoming)))
    }

    func testTheWorkspaceOwnCountDecidesWhenItIsFull() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        let own = visibleCount + 1
        fixture.controller.settings.workspaces.configurations = fixture.controller.settings.workspaces
            .configurations.map {
                $0.name == Fixture.primaryName
                    ? $0.with(visibleContainers: [WorkspaceVisibleContainerCount(monitor: fixture.primary, count: own)])
                    : $0
            }
        let first = try await admitColumns(visibleCount, in: fixture)
        try fixture.focus(first)

        let below = fixture.window()
        await fixture.admit(below)
        _ = try fixture.plan()
        try fixture.assertOwnColumn(below, displayMode: .normal)
        XCTAssertEqual(fixture.engine.columns(in: fixture.source).count, own)

        try fixture.focus(first)
        let atCount = fixture.window()
        await fixture.admit(atCount)
        _ = try fixture.plan()
        try assertTab(atCount, after: first, in: fixture)
    }

    func testAMatchingInitLuauPlacementWins() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        try await fixture.script.load("""
        omniwm.placement({ niri = { otherwise = {kind = "own-column", tabbed = true} } })
        """)
        let first = try await admitColumns(visibleCount, in: fixture, displayMode: .tabbed)
        try fixture.focus(first)

        let incoming = fixture.window()
        await fixture.admit(incoming)
        _ = try fixture.plan()

        try fixture.assertOwnColumn(incoming, displayMode: .tabbed)
    }

    func testTheCommandTogglesTheSetting() throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        let command = HotkeyCommand.sizing(.toggleTabWhenVCFull)

        XCTAssertEqual(fixture.controller.commandHandler.performCommand(command), .executed)
        XCTAssertFalse(fixture.controller.settings.niri.tabWhenVCFull)
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(command), .executed)
        XCTAssertTrue(fixture.controller.settings.niri.tabWhenVCFull)
    }

    func testAConfigFromBeforeTheToggleGetsItsKey() throws {
        let id = "toggleTabWhenVCFull"
        let defaults = HotkeyBindingRegistry.defaults()
        let expected = try XCTUnwrap(defaults.first { $0.id == id }?.binding)
        XCTAssertNotEqual(expected, .unassigned)
        let older = defaults
            .filter { $0.id != id && !HotkeyBindingRegistry.idsGivenTheirDefaultWhenMissing.contains($0.id) }
            .map { PersistedHotkeyBinding(id: $0.id, trigger: $0.binding) }

        let resolved = try HotkeyBindingRegistry.resolve(older)

        XCTAssertEqual(resolved.first { $0.id == id }?.binding, expected)
    }

    private func makeFixture() throws -> Fixture {
        let fixture = try Fixture()
        fixture.controller.settings.niri.visibleContainerCount = visibleCount
        fixture.controller.settings.niri.tabWhenVCFull = true
        return fixture
    }

    private func admitColumns(
        _ count: Int, in fixture: Fixture, displayMode: ColumnDisplay = .normal
    ) async throws -> Fixture.Window {
        var windows: [Fixture.Window] = []
        for _ in 0 ..< count {
            let window = fixture.window()
            await fixture.admit(window)
            _ = try fixture.plan()
            try fixture.assertOwnColumn(window, displayMode: displayMode)
            windows.append(window)
        }
        XCTAssertEqual(fixture.engine.columns(in: fixture.source).count, count)
        return try XCTUnwrap(windows.first)
    }

    private func assertTab(
        _ window: Fixture.Window, after anchor: Fixture.Window, in fixture: Fixture,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let column = try fixture.column(window)
        XCTAssertTrue(column === (try fixture.column(anchor)), file: file, line: line)
        XCTAssertEqual(column.displayMode, .tabbed, file: file, line: line)
        XCTAssertEqual(column.windowNodes.map(\.token), [anchor.token, window.token], file: file, line: line)
    }
}
