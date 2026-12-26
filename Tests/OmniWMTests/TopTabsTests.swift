// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
@testable import OmniWM
import OmniWMAutomation
import XCTest

@MainActor
final class TopTabsTests: XCTestCase {
    private typealias Fixture = NiriInitialPlacementFixture

    private let columnCount = 2

    func testANewTabOpensAtTheRightEndOfTheTopBar() async throws {
        for position in TabRailPosition.allCases {
            let fixture = try makeFixture(position: position)
            defer { fixture.stop() }
            try set(.init(place: .focused, join: .tabbed), in: fixture)

            let opened = try await open(3, in: fixture)

            XCTAssertEqual(try tabs(with: opened[0], in: fixture), position == .top ? opened : opened.reversed())
            XCTAssertEqual(try activeTab(with: opened[0], in: fixture), opened.last)
        }
    }

    func testAScriptedTabOpensAtTheRightEndOfTheTopBar() async throws {
        for position in TabRailPosition.allCases {
            let fixture = try makeFixture(position: position)
            defer { fixture.stop() }
            try await fixture.script.load("omniwm.placement({ niri = { otherwise = {kind = \"focused-tab\"} } })")

            let opened = try await open(3, in: fixture)

            XCTAssertEqual(try tabs(with: opened[0], in: fixture), position == .top ? opened : opened.reversed())
            XCTAssertEqual(try activeTab(with: opened[0], in: fixture), opened.last)
        }
    }

    func testATabJoiningAFullPageTakesHeightAndLeavesWidthsAndNeighboursAlone() async throws {
        let fixture = try makeFixture(position: .top)
        defer { fixture.stop() }
        fixture.controller.settings.niri.fitToVisibleContainerCount = true
        fixture.controller.settings.niri.shrinkToFit = true
        fixture.controller.settings.niri.visibleContainerCount = columnCount
        fixture.controller.updateNiriConfig(visibleContainerCount: columnCount, shrinkToFit: true)
        fixture.controller.applyNiriStripPolicies()
        try set(.init(place: .focused, join: .tabbed, joinsWhenFull: true), in: fixture)
        let page = try await open(columnCount, in: fixture)
        XCTAssertEqual(fixture.engine.columns(in: fixture.source).count, columnCount)
        let before = try fixture.plan()
        let joined = try before.frame(for: page[columnCount - 1])
        let neighbour = try before.frame(for: page[0])

        let incoming = try await open(1, in: fixture)[0]

        let after = try fixture.plan()
        XCTAssertEqual(fixture.engine.columns(in: fixture.source).count, columnCount)
        XCTAssertEqual(try after.frame(for: page[0]), neighbour)
        XCTAssertEqual(
            try after.frame(for: incoming),
            joined.divided(atDistance: TabBarMetrics.reservedHeight, from: .maxYEdge).remainder
        )
    }

    private func makeFixture(position: TabRailPosition) throws -> Fixture {
        let fixture = try Fixture()
        fixture.controller.settings.niri.visibleContainerCount = 1
        fixture.controller.setTabRailPosition(position)
        return fixture
    }

    private func set(_ rule: NewWindowRule, in fixture: Fixture) throws {
        let entries = WorkspaceNewWindows.setting(rule, on: fixture.primary, in: nil)
        let workspaces = fixture.controller.settings.workspaces
        workspaces.configurations = workspaces.configurations.map {
            $0.name == Fixture.primaryName ? $0.with(newWindows: entries) : $0
        }
        fixture.controller.applyNewWindowRules()
        XCTAssertEqual(fixture.engine.newWindowRule(in: fixture.source), rule)
    }

    private func open(_ count: Int, in fixture: Fixture) async throws -> [WindowToken] {
        var tokens: [WindowToken] = []
        for _ in 0 ..< count {
            let window = fixture.window()
            await fixture.admit(window)
            _ = try fixture.plan()
            try fixture.focus(window)
            tokens.append(window.token)
        }
        return tokens
    }

    private func rail(with token: WindowToken, in fixture: Fixture) throws -> TabRailInfo {
        try XCTUnwrap(fixture.controller.niriLayoutHandler.desiredTabRailInfos().first {
            $0.tabs.contains { $0.token == token }
        })
    }

    private func tabs(with token: WindowToken, in fixture: Fixture) throws -> [WindowToken] {
        try rail(with: token, in: fixture).tabs.sorted { $0.visualIndex < $1.visualIndex }.compactMap(\.token)
    }

    private func activeTab(with token: WindowToken, in fixture: Fixture) throws -> WindowToken? {
        let rail = try rail(with: token, in: fixture)
        return rail.tabs.first { $0.visualIndex == rail.activeVisualIndex }?.token
    }
}
