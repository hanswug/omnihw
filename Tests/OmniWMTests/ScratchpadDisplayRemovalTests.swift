// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class ScratchpadDisplayRemovalTests: XCTestCase {
    private let removedDisplay = Monitor.ID(displayId: 9_901)

    private func hiddenScratchpad(
        in controller: WMController,
        pid: pid_t,
        windowId: Int,
        referenceMonitorId: Monitor.ID
    ) throws -> WindowToken {
        let workspaceId = try XCTUnwrap(
            controller.workspaceManager.workspaceId(for: "1", createIfMissing: true)
        )
        let token = controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: windowId),
            pid: pid,
            windowId: windowId,
            to: workspaceId,
            mode: .floating
        )
        controller.workspaceManager.setHiddenState(
            HiddenState(proportionalPosition: .zero, referenceMonitorId: referenceMonitorId, reason: .scratchpad),
            for: token
        )
        return token
    }

    private func rescan(_ controller: WMController, token: WindowToken, frame: CGRect) -> Set<WindowToken> {
        var seenKeys: Set<WindowToken> = []
        controller.layoutRefreshController.preserveScratchpadHiddenWindowsDuringFullRescan(
            controller.workspaceManager.allEntries(),
            windowServerInfoByWindowId: [
                token.windowId: WindowServerInfo(
                    id: UInt32(token.windowId),
                    pid: token.pid,
                    level: 0,
                    frame: ScreenCoordinateSpace.toWindowServer(rect: frame)
                )
            ],
            seenKeys: &seenKeys,
            hasPinnedAXElement: { _ in false }
        )
        return seenKeys
    }

    func testScratchpadMovedOffARemovedDisplayStaysHidden() throws {
        let controller = WindowAdmissionTestSupport.controller()
        let monitor = try XCTUnwrap(controller.workspaceManager.monitors.first)
        XCTAssertNil(controller.workspaceManager.monitor(byId: removedDisplay))
        let token = try hiddenScratchpad(
            in: controller, pid: 72_101, windowId: 72_102, referenceMonitorId: removedDisplay
        )
        let relocated = CGRect(
            x: monitor.visibleFrame.midX - 320,
            y: monitor.visibleFrame.midY - 240,
            width: 640,
            height: 480
        )

        let seenKeys = rescan(controller, token: token, frame: relocated)

        XCTAssertEqual(seenKeys, [token])
        let hiddenState = try XCTUnwrap(controller.workspaceManager.hiddenState(for: token))
        XCTAssertTrue(hiddenState.isScratchpad)
        XCTAssertEqual(hiddenState.referenceMonitorId, removedDisplay)
    }

    func testScratchpadMovedIntoViewByADisplayComingBackStaysHidden() throws {
        let controller = WindowAdmissionTestSupport.controller()
        let manager = controller.workspaceManager
        let monitor = try XCTUnwrap(manager.monitors.first)
        let token = try hiddenScratchpad(
            in: controller, pid: 72_105, windowId: 72_106, referenceMonitorId: monitor.id
        )
        let frame = monitor.frame
        let returning = Monitor(
            id: removedDisplay, displayId: removedDisplay.displayId,
            frame: frame.offsetBy(dx: frame.width, dy: 0), visibleFrame: frame.offsetBy(dx: frame.width, dy: 0),
            hasNotch: false, name: "Returning"
        )
        let moved = CGRect(x: frame.midX - 320, y: frame.midY - 240, width: 640, height: 480)
        let parked = CGRect(origin: CGPoint(x: returning.frame.maxX - 1, y: frame.midY), size: moved.size)

        MonitorConfigurationHandler(
            controller: controller, inventory: NativeSpaceInventoryController(controller: controller)
        ).applyMonitorConfigurationChanged(currentMonitors: manager.monitors + [returning])
        defer { controller.layoutRefreshController.resetState() }

        XCTAssertNotNil(manager.monitor(byId: monitor.id))
        XCTAssertEqual(rescan(controller, token: token, frame: moved), [token])
        XCTAssertEqual(manager.hiddenState(for: token)?.isScratchpad, true)
        XCTAssertEqual(rescan(controller, token: token, frame: moved), [token])
        XCTAssertEqual(manager.hiddenState(for: token)?.isScratchpad, true)

        controller.axManager.parkLedger.clearParkPending(for: token.windowId, pid: token.pid)
        _ = rescan(controller, token: token, frame: parked)
        _ = rescan(controller, token: token, frame: moved)
        XCTAssertNil(manager.hiddenState(for: token))
    }

    func testScratchpadShownOnAConnectedDisplayIsAdoptedAsVisible() throws {
        let controller = WindowAdmissionTestSupport.controller()
        let monitor = try XCTUnwrap(controller.workspaceManager.monitors.first)
        let token = try hiddenScratchpad(
            in: controller, pid: 72_103, windowId: 72_104, referenceMonitorId: monitor.id
        )
        let shown = CGRect(
            x: monitor.visibleFrame.midX - 320,
            y: monitor.visibleFrame.midY - 240,
            width: 640,
            height: 480
        )

        let seenKeys = rescan(controller, token: token, frame: shown)

        XCTAssertEqual(seenKeys, [token])
        XCTAssertNil(controller.workspaceManager.hiddenState(for: token))
    }
}
