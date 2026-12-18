// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import CoreGraphics
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class ScratchpadRescanParkSnapshotTests: XCTestCase {
    private let shownFrame = CGRect(x: 120, y: 80, width: 900, height: 620)

    func testAParkInFlightAtTheSnapshotKeepsTheWindowHidden() throws {
        let fixture = try makeFixture()
        var seenKeys: Set<WindowToken> = []

        fixture.preserve(parkingAtSnapshot: [fixture.token.windowId], seenKeys: &seenKeys)

        XCTAssertFalse(fixture.controller.axManager.pendingParkWindowIds.contains(fixture.token.windowId))
        XCTAssertEqual(seenKeys, [fixture.token])
        XCTAssertEqual(fixture.controller.workspaceManager.hiddenState(for: fixture.token)?.isScratchpad, true)
    }

    func testWithoutAParkInFlightAVisibleSnapshotStillShowsTheWindow() throws {
        let fixture = try makeFixture()
        var seenKeys: Set<WindowToken> = []

        fixture.preserve(parkingAtSnapshot: [], seenKeys: &seenKeys)

        XCTAssertEqual(seenKeys, [fixture.token])
        XCTAssertNil(fixture.controller.workspaceManager.hiddenState(for: fixture.token))
    }

    func testTheRescanStartRecordsTheParksInFlight() throws {
        let fixture = try makeFixture()
        let ledger = fixture.controller.axManager.parkLedger

        ledger.markParkPending(for: fixture.token.windowId, pid: fixture.token.pid)
        XCTAssertEqual(FullRescanStartState(controller: fixture.controller).parkingWindowIds, [fixture.token.windowId])

        ledger.clearParkPending(for: fixture.token.windowId, pid: fixture.token.pid)
        XCTAssertEqual(FullRescanStartState(controller: fixture.controller).parkingWindowIds, [])
    }

    @MainActor
    private struct Fixture {
        let controller: WMController
        let token: WindowToken
        let snapshotFrame: CGRect

        func preserve(parkingAtSnapshot: Set<Int>, seenKeys: inout Set<WindowToken>) {
            controller.layoutRefreshController.preserveScratchpadHiddenWindowsDuringFullRescan(
                controller.workspaceManager.allEntries(),
                windowServerInfoByWindowId: [
                    token.windowId: WindowServerInfo(
                        id: UInt32(token.windowId), pid: token.pid, level: 0, frame: snapshotFrame
                    )
                ],
                parkingWindowIdsAtSnapshot: parkingAtSnapshot,
                seenKeys: &seenKeys,
                hasPinnedAXElement: { _ in false }
            )
        }
    }

    private func makeFixture() throws -> Fixture {
        let controller = WindowAdmissionTestSupport.controller()
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(for: "1", createIfMissing: true))
        let pid: pid_t = 74_201
        let windowId = 74_202
        let token = controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: windowId),
            pid: pid,
            windowId: windowId,
            to: workspaceId,
            mode: .floating
        )
        controller.workspaceManager.setFloatingState(
            FloatingState(
                lastFrame: shownFrame,
                normalizedOrigin: nil,
                referenceMonitorId: nil,
                restoreToFloating: true
            ),
            for: token
        )
        controller.workspaceManager.setHiddenState(
            HiddenState(proportionalPosition: .zero, referenceMonitorId: nil, reason: .scratchpad),
            for: token
        )
        return Fixture(
            controller: controller,
            token: token,
            snapshotFrame: ScreenCoordinateSpace.toWindowServer(rect: shownFrame)
        )
    }
}
