// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
@testable import OmniWM
import XCTest

@MainActor
final class WindowRelaunchRestorePageTests: XCTestCase {
    private let visibleCount = 2

    func testAReopenedAppsWindowReturnsToItsWorkspaceAsTheLastColumnAndThePagesRefill() throws {
        let fixture = try RelaunchFixture()
        fixture.controller.settings.niri.visibleContainerCount = visibleCount
        fixture.controller.applyNiriVisibleContainerSettings()
        fixture.controller.niriLayoutHandler.updateNiriConfig(shrinkToFit: true)
        let engine = try XCTUnwrap(fixture.engine)
        XCTAssertTrue(engine.shrinkToFit)
        let windows = (0 ..< 2 * visibleCount).map { index in
            fixture.admit(
                pid: pid_t(921 + index), windowId: 521 + index, title: "Window \(index)",
                bundleId: "com.example.page\(index)", to: fixture.second
            )
        }
        fixture.layout(fixture.second)
        let before = columnWidths(engine, fixture.second)
        let reopened = 1

        fixture.controller.axEventHandler.handleAppTerminated(pid: pid_t(921 + reopened))
        fixture.layout(fixture.second)
        XCTAssertEqual(columnOrder(engine, fixture.second).count, windows.count - 1)
        let relaunched = fixture.admit(
            pid: 941, windowId: 541, title: "Window \(reopened)",
            bundleId: "com.example.page\(reopened)", to: fixture.first
        )
        fixture.layout(fixture.second)
        fixture.layout(fixture.second)

        XCTAssertEqual(fixture.manager.workspace(for: relaunched), fixture.second)
        var expected = windows.map { [$0] }
        expected.remove(at: reopened)
        XCTAssertEqual(columnOrder(engine, fixture.second), expected + [[relaunched]])
        let after = columnWidths(engine, fixture.second)
        XCTAssertEqual(after.count, before.count)
        for (width, wanted) in zip(after, before) {
            XCTAssertEqual(width, wanted, accuracy: 1)
        }
    }

    private func columnOrder(_ engine: NiriLayoutEngine, _ workspaceId: WorkspaceDescriptor.ID) -> [[WindowToken]] {
        engine.columns(in: workspaceId).map { $0.windowNodes.map(\.token) }
    }

    private func columnWidths(_ engine: NiriLayoutEngine, _ workspaceId: WorkspaceDescriptor.ID) -> [CGFloat] {
        engine.columns(in: workspaceId).map(\.settledWidth)
    }
}
