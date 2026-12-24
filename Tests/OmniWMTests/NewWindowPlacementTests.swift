// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
@testable import OmniWM
import OmniWMAutomation
import XCTest

@MainActor
final class NewWindowPlacementTests: XCTestCase {
    private typealias Fixture = NiriInitialPlacementFixture

    private let columnCount = 3
    private let focusedIndex = 1

    func testWhereWithNewColumn() async throws {
        let expected: [IPCNewWindowPlace: Int] = [
            .first: 0, .last: columnCount, .left: focusedIndex, .right: focusedIndex + 1, .focused: focusedIndex + 1
        ]
        for place in IPCNewWindowPlace.allCases {
            let fixture = try makeFixture()
            defer { fixture.stop() }
            let windows = try await admitColumns(columnCount, in: fixture)
            try set(.init(place: place), in: fixture)
            try fixture.focus(windows[focusedIndex])

            let incoming = try await open(in: fixture)

            var order = windows.map(\.token)
            try order.insert(incoming.token, at: XCTUnwrap(expected[place]))
            XCTAssertEqual(tokens(in: fixture), order.map { [$0] }, "\(place)")
        }
    }

    func testWhereWithAJoin() async throws {
        let expected: [IPCNewWindowPlace: Int] = [
            .first: 0, .last: columnCount - 1, .left: focusedIndex - 1, .right: focusedIndex + 1, .focused: focusedIndex
        ]
        for place in IPCNewWindowPlace.allCases {
            for join in [IPCNewWindowJoin.tabbed, .stacked] {
                let fixture = try makeFixture()
                defer { fixture.stop() }
                let windows = try await admitColumns(columnCount, in: fixture)
                try set(.init(place: place, join: join), in: fixture)
                try fixture.focus(windows[focusedIndex])

                let incoming = try await open(in: fixture)

                let index = try XCTUnwrap(expected[place])
                var order = windows.map { [$0.token] }
                order[index].insert(incoming.token, at: join == .tabbed ? 1 : 0)
                XCTAssertEqual(tokens(in: fixture), order, "\(place) \(join)")
                let column = try fixture.column(incoming)
                XCTAssertEqual(column.displayMode, join == .tabbed ? .tabbed : .normal)
                XCTAssertTrue(column.activeWindow?.token == incoming.token)
            }
        }
    }

    func testAJoinPastTheEdgeTakesTheFocusedColumn() async throws {
        for (place, focused) in [(IPCNewWindowPlace.left, 0), (.right, columnCount - 1)] {
            let fixture = try makeFixture()
            defer { fixture.stop() }
            let windows = try await admitColumns(columnCount, in: fixture)
            try set(.init(place: place, join: .tabbed), in: fixture)
            try fixture.focus(windows[focused])

            let incoming = try await open(in: fixture)

            XCTAssertTrue(try fixture.column(incoming) === fixture.column(windows[focused]))
        }
    }

    func testAJoinSetsTheColumnToTabsOrAStack() async throws {
        for (join, before) in [(IPCNewWindowJoin.tabbed, ColumnDisplay.normal), (.stacked, .tabbed)] {
            let fixture = try makeFixture()
            defer { fixture.stop() }
            let windows = try await admitColumns(1, in: fixture)
            try set(.init(place: .focused, join: before == .tabbed ? .tabbed : .stacked), in: fixture)
            try fixture.focus(windows[0])
            let second = try await open(in: fixture)
            XCTAssertEqual(try fixture.column(second).displayMode, before)
            try set(.init(place: .focused, join: join), in: fixture)

            let third = try await open(in: fixture)

            let column = try fixture.column(third)
            XCTAssertEqual(column.windowNodes.count, 3)
            XCTAssertEqual(column.displayMode, before == .tabbed ? .normal : .tabbed)
            XCTAssertEqual(column.windowNodes.filter(\.isHiddenInTabbedMode).count, join == .tabbed ? 2 : 0)
        }
    }

    func testTheWatcherJoinsOnlyWhenTheWorkspaceIsFull() async throws {
        for join in [IPCNewWindowJoin.tabbed, .stacked] {
            let fixture = try makeFixture()
            defer { fixture.stop() }
            fixture.controller.settings.niri.visibleContainerCount = columnCount
            try set(.init(place: .focused, join: join, joinsWhenFull: true), in: fixture)
            let windows = try await admitColumns(columnCount, in: fixture)
            try fixture.focus(windows[0])

            let incoming = try await open(in: fixture)

            XCTAssertEqual(tokens(in: fixture).count, columnCount)
            XCTAssertTrue(try fixture.column(incoming) === fixture.column(windows[0]))
        }
    }

    func testTheWatcherReadsTheWorkspaceOwnCount() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        fixture.controller.settings.niri.visibleContainerCount = 1
        try set(.init(place: .last, join: .tabbed, joinsWhenFull: true), in: fixture)
        let own = WorkspaceVisibleContainerCount(monitor: fixture.primary, count: 2)
        updateRow(in: fixture) { $0.with(visibleContainers: [own]) }

        _ = try await admitColumns(own.count, in: fixture)
        let incoming = try await open(in: fixture)

        XCTAssertEqual(tokens(in: fixture).count, own.count)
        XCTAssertEqual(try fixture.column(incoming).windowNodes.count, 2)
    }

    func testAMatchingInitLuauPlacementWins() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        try await fixture.script.load("""
        omniwm.placement({ niri = { otherwise = {kind = "own-column", tabbed = true} } })
        """)
        try set(.init(place: .focused, join: .stacked), in: fixture)
        _ = try await open(in: fixture)

        let incoming = try await open(in: fixture)

        try fixture.assertOwnColumn(incoming, displayMode: .tabbed)
    }

    func testAFloatPutBackFollowsTheRule() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        let windows = try await admitColumns(columnCount, in: fixture)
        try set(.init(place: .first, join: .tabbed), in: fixture)
        let floated = windows[columnCount - 1]
        XCTAssertTrue(fixture.manager.setWindowMode(.floating, for: floated.token))
        _ = try fixture.plan()
        try fixture.focus(windows[focusedIndex])

        XCTAssertTrue(fixture.manager.setWindowMode(.tiling, for: floated.token))
        _ = try fixture.plan()

        XCTAssertEqual(tokens(in: fixture), [[windows[0].token, floated.token], [windows[1].token]])
    }

    func testAStackWithoutRoomOpensAColumnNextToIt() throws {
        for fits in [true, false] {
            let engine = NiriLayoutEngine()
            let workspace = WorkspaceDescriptor.ID()
            let area = CGRect(x: 0, y: 0, width: 1_600, height: 900)
            let monitor = Monitor(
                id: .init(displayId: 531_020), displayId: 531_020, frame: area, visibleFrame: area,
                hasNotch: false, name: "Stack Room"
            )
            engine.moveWorkspace(workspace, to: monitor.id, monitor: monitor)
            engine.setNewWindowRule(.init(place: .first, join: .stacked), for: workspace, on: monitor.id)
            let present = (1 ... columnCount).map { WindowToken(pid: 1, windowId: $0) }
            let incoming = WindowToken(pid: 1, windowId: columnCount + 1)
            _ = engine.syncWindows(present, in: workspace, selectedNodeId: nil)
            let order = engine.columns(in: workspace).flatMap { $0.windowNodes.map(\.token) }
            let context = NiriInteractionContext(
                workspaceId: workspace, motion: .disabled, workingFrame: area, gaps: 10, orientation: .horizontal
            )
            let half = (area.height - context.gaps * 3) / 2
            let minimum = WindowSizeConstraints(
                minSize: CGSize(width: 1, height: fits ? half : half + 1), maxSize: .zero, isFixed: false
            )
            engine.updateWindowConstraints(for: order[0], constraints: minimum, in: workspace, motion: .disabled)

            _ = engine.syncWindows(
                present + [incoming], in: workspace, selectedNodeId: nil,
                join: NiriArrivalJoin(context: context) { _ in minimum }
            )

            let first = fits ? [[incoming, order[0]]] : [[order[0]], [incoming]]
            XCTAssertEqual(
                engine.columns(in: workspace).map { $0.windowNodes.map(\.token) },
                first + order.dropFirst().map { [$0] }
            )
            let notes = engine.takeArrivalNotes()
            XCTAssertEqual(notes.withoutRoom, fits ? [] : [incoming])
            XCTAssertEqual(notes.stacks.map(\.token), fits ? [incoming] : [])
        }
    }

    func testAWindowRefusingItsHeightInTheStackGetsItsOwnColumn() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        let windows = try await admitColumns(1, in: fixture)
        try set(.init(place: .focused, join: .tabbed), in: fixture)
        try fixture.focus(windows[0])
        let second = try await open(in: fixture)
        try set(.init(place: .focused, join: .stacked), in: fixture)
        let third = try await open(in: fixture)
        XCTAssertEqual(try fixture.column(third).displayMode, .normal)
        let full = fixture.primary.visibleFrame
        fixture.controller.mouseEventHandler.nativeWindowFrameProvider = { _ in full }

        XCTAssertTrue(fixture.controller.niriLayoutHandler.unstackArrival(
            refusedBy: third.token, in: fixture.source, engine: fixture.engine
        ))

        XCTAssertEqual(tokens(in: fixture), [[windows[0].token, second.token], [third.token]])
        XCTAssertEqual(try fixture.column(second).displayMode, .tabbed)
        XCTAssertFalse(fixture.controller.niriLayoutHandler.unstackArrival(
            refusedBy: third.token, in: fixture.source, engine: fixture.engine
        ))
    }

    func testTheViewFollowsATabOnAnotherPage() async throws {
        let fixture = try makeFixture()
        defer { fixture.stop() }
        fixture.controller.settings.niri.fitToVisibleContainerCount = true
        fixture.controller.settings.niri.shrinkToFit = true
        fixture.controller.settings.niri.visibleContainerCount = 1
        fixture.controller.updateNiriConfig(visibleContainerCount: 1, shrinkToFit: true)
        fixture.controller.applyNiriStripPolicies()
        let windows = try await admitColumns(columnCount, in: fixture)
        try set(.init(place: .last, join: .tabbed), in: fixture)
        try fixture.focus(windows[0])
        _ = try fixture.plan()

        let incoming = try await open(in: fixture)

        let state = fixture.manager.niriViewportState(for: fixture.source)
        XCTAssertEqual(state.activeColumnIndex, columnCount - 1)
        XCTAssertEqual(fixture.controller.hudPagePosition(in: fixture.source)?.number, columnCount)
        XCTAssertEqual(try fixture.column(incoming).windowNodes.count, 2)
    }

    private func makeFixture() throws -> Fixture {
        let fixture = try Fixture()
        fixture.controller.settings.niri.visibleContainerCount = 1
        return fixture
    }

    private func updateRow(in fixture: Fixture, _ change: (WorkspaceConfiguration) -> WorkspaceConfiguration) {
        let workspaces = fixture.controller.settings.workspaces
        workspaces.configurations = workspaces.configurations.map { $0.name == Fixture.primaryName ? change($0) : $0 }
    }

    private func set(_ rule: NewWindowRule, in fixture: Fixture) throws {
        let entries = WorkspaceNewWindows.setting(rule, on: fixture.primary, in: nil)
        updateRow(in: fixture) { $0.with(newWindows: entries) }
        fixture.controller.applyNewWindowRules()
        XCTAssertEqual(fixture.engine.newWindowRule(in: fixture.source), rule)
    }

    private func open(in fixture: Fixture) async throws -> Fixture.Window {
        let window = fixture.window()
        await fixture.admit(window)
        _ = try fixture.plan()
        return window
    }

    private func admitColumns(_ count: Int, in fixture: Fixture) async throws -> [Fixture.Window] {
        var windows: [Fixture.Window] = []
        for _ in 0 ..< count {
            let window = try await open(in: fixture)
            try fixture.assertOwnColumn(window, displayMode: .normal)
            try fixture.focus(window)
            windows.append(window)
        }
        XCTAssertEqual(tokens(in: fixture), windows.map { [$0.token] })
        return windows
    }

    private func tokens(in fixture: Fixture) -> [[WindowToken]] {
        fixture.engine.columns(in: fixture.source).map { $0.windowNodes.map(\.token) }
    }
}
