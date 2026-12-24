// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
@testable import OmniWM
import OmniWMAutomation
import XCTest

@MainActor
final class NewWindowCommandTests: XCTestCase {
    private typealias Fixture = NiriInitialPlacementFixture

    func testCyclingWhereVisitsEveryPlaceAndReturns() throws {
        let fixture = try Fixture()
        defer { fixture.stop() }
        var visited: [IPCNewWindowPlace] = []
        for _ in IPCNewWindowPlace.allCases {
            XCTAssertEqual(perform(.cyclePlace, in: fixture), .executed)
            visited.append(rule(in: fixture).place)
        }
        XCTAssertEqual(Set(visited), Set(IPCNewWindowPlace.allCases))
        XCTAssertEqual(rule(in: fixture), .standard)
        XCTAssertNil(row(in: fixture)?.newWindows)
    }

    func testTheWatcherSkipsNewColumn() throws {
        let fixture = try Fixture()
        defer { fixture.stop() }
        XCTAssertEqual(perform(.toggleJoinWhenFull, in: fixture), .executed)
        XCTAssertEqual(rule(in: fixture), .init(join: .tabbed, joinsWhenFull: true))
        XCTAssertEqual(perform(.cycleJoin, in: fixture), .executed)
        XCTAssertEqual(rule(in: fixture).join, .stacked)
        XCTAssertEqual(perform(.cycleJoin, in: fixture), .executed)
        XCTAssertEqual(rule(in: fixture).join, .tabbed)
        XCTAssertEqual(perform(.setJoin(.newColumn), in: fixture), .noChange)

        XCTAssertEqual(perform(.setJoin(.stacked), in: fixture), .executed)
        XCTAssertEqual(perform(.toggleJoinWhenFull, in: fixture), .executed)

        XCTAssertEqual(rule(in: fixture), .standard)
    }

    func testCyclingHowWithoutTheWatcher() throws {
        let fixture = try Fixture()
        defer { fixture.stop() }
        for join in [IPCNewWindowJoin.tabbed, .stacked, .newColumn] {
            XCTAssertEqual(perform(.cycleJoin, in: fixture), .executed)
            XCTAssertEqual(rule(in: fixture).join, join)
        }
    }

    func testTheWatcherStartsWithHowTheWhereColumnIs() async throws {
        for (join, expected) in [
            (IPCNewWindowJoin.newColumn, IPCNewWindowJoin.tabbed), (.tabbed, .tabbed), (.stacked, .stacked)
        ] {
            let fixture = try Fixture()
            defer { fixture.stop() }
            for _ in 0 ..< 2 {
                let window = fixture.window()
                await fixture.admit(window)
                _ = try fixture.plan()
                XCTAssertNotEqual(perform(.setJoin(join), in: fixture), .workspaceStateConflict)
            }
            _ = perform(.setJoin(.newColumn), in: fixture)

            XCTAssertEqual(perform(.toggleJoinWhenFull, in: fixture), .executed)

            XCTAssertEqual(rule(in: fixture).join, expected)
        }
    }

    func testABarClickChangesTheWorkspaceOnThatDisplay() throws {
        let fixture = try Fixture()
        defer { fixture.stop() }
        let handler = fixture.controller.commandHandler
        let source = CommandHandler.Source.shell(fixture.secondary.id)

        XCTAssertEqual(handler.performCommand(.workspace(.newWindows(.setPlace(.first))), source: source), .executed)
        XCTAssertEqual(handler.performCommand(.sizing(.setVisibleContainers(3)), source: source), .executed)

        XCTAssertEqual(rule(in: fixture), .standard)
        XCTAssertNil(row(in: fixture)?.visibleContainers)
        let other = row(Fixture.secondaryName, in: fixture)
        XCTAssertEqual(WorkspaceNewWindows.rule(in: other?.newWindows, on: fixture.secondary)?.place, .first)
        XCTAssertEqual(WorkspaceVisibleContainers.ownCount(in: other?.visibleContainers, on: fixture.secondary), 3)
    }

    func testEachDisplayKeepsItsOwnRule() throws {
        let fixture = try Fixture()
        defer { fixture.stop() }
        let first = NewWindowRule(place: .first)
        let stacked = NewWindowRule(join: .stacked, joinsWhenFull: true)
        var entries = WorkspaceNewWindows.setting(first, on: fixture.primary, in: nil)
        entries = WorkspaceNewWindows.setting(stacked, on: fixture.secondary, in: entries)

        XCTAssertEqual(WorkspaceNewWindows.rule(in: entries, on: fixture.primary), first)
        XCTAssertEqual(WorkspaceNewWindows.rule(in: entries, on: fixture.secondary), stacked)
        entries = WorkspaceNewWindows.setting(.standard, on: fixture.primary, in: entries)
        XCTAssertEqual(entries?.map(\.rule), [stacked])
    }

    func testADwindleWorkspaceHasNoRule() throws {
        let fixture = try Fixture(layout: .dwindle)
        defer { fixture.stop() }
        XCTAssertEqual(perform(.cyclePlace, in: fixture), .noChange)
        XCTAssertNil(fixture.controller.newWindowRule(shownOn: fixture.primary))
        XCTAssertNotNil(fixture.controller.newWindowRule(shownOn: fixture.secondary))
    }

    func testTheRuleRoundTripsThroughTheSettingsFile() throws {
        let fixture = try Fixture()
        defer { fixture.stop() }
        let rule = NewWindowRule(place: .focused, join: .stacked, joinsWhenFull: true)
        let entries = WorkspaceNewWindows.setting(rule, on: fixture.primary, in: nil)
        var export = SettingsExport.defaults()
        export.workspaceConfigurations = [WorkspaceConfiguration(name: "1").with(newWindows: entries)]

        let decoded = try SettingsLuauFixture.decode(SettingsLuauFixture.source(SettingsLuauFixture.fields(export)))

        XCTAssertEqual(decoded.workspaceConfigurations, export.workspaceConfigurations)
    }

    func testAHandEditedWatcherWithNewColumnJoinsAsTabs() {
        let rule = NewWindowRule(join: .newColumn, joinsWhenFull: true)
        XCTAssertEqual(rule.join(columnCount: 1, visibleCount: 2), .newColumn)
        XCTAssertEqual(rule.join(columnCount: 2, visibleCount: 2), .tabbed)
    }

    func testConfigsFromBeforeTheRuleGetTheirKeys() throws {
        let ids = ["toggleJoinWhenVCFull", "cycleNewWindowWhere", "cycleNewWindowHow"]
        let defaults = HotkeyBindingRegistry.defaults()
        let older = defaults
            .filter { !HotkeyBindingRegistry.idsGivenTheirDefaultWhenMissing.contains($0.id) }
            .map { PersistedHotkeyBinding(id: $0.id, trigger: $0.binding) }

        let resolved = try HotkeyBindingRegistry.resolve(older)

        for id in ids {
            let expected = try XCTUnwrap(defaults.first { $0.id == id }?.binding)
            XCTAssertNotEqual(expected, .unassigned)
            XCTAssertEqual(resolved.first { $0.id == id }?.binding, expected)
        }
        XCTAssertEqual(HotkeyBindingRegistry.canonicalizeSavedID("toggleTabWhenVCFull"), ids[0])
    }

    private func perform(_ action: NewWindowAction, in fixture: Fixture) -> ExternalCommandResult {
        fixture.controller.commandHandler.performCommand(.workspace(.newWindows(action)))
    }

    private func row(_ name: String = Fixture.primaryName, in fixture: Fixture) -> WorkspaceConfiguration? {
        fixture.controller.settings.workspaces.configurations.first { $0.name == name }
    }

    private func rule(in fixture: Fixture) -> NewWindowRule {
        fixture.controller.newWindowRule(forWorkspaceNamed: Fixture.primaryName, on: fixture.primary)
    }
}
