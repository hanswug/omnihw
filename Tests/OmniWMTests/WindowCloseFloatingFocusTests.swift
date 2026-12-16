// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class WindowCloseFloatingFocusTests: XCTestCase {
    func testClosingAFocusedFloatKeepsTheWorkspaceWhenTheAppFocusesItsOtherWindowFirst() async throws {
        let fixture = try makeFixture()
        defer { stop(fixture) }
        let controller = fixture.controller

        let probeId = try observeRemoteFocus(in: fixture)
        XCTAssertEqual(controller.activeWorkspace()?.id, fixture.localWorkspaceId)

        controller.axEventHandler.handleCGSEvent(.closed(windowId: UInt32(fixture.closingToken.windowId)))
        await controller.axEventHandler.lifecycleQueries.task?.value
        controller.deadlineWheel.cancel(intentId: probeId)
        controller.axEventHandler.handleIntentExpired(probeId)
        controller.eventIntake.drainNow()
        await controller.axEventHandler.awaitPendingManagedReplacementBursts(for: [fixture.pid])
        await WindowAdmissionTestSupport.drainLayoutRefreshes(controller)

        XCTAssertNil(controller.workspaceManager.entry(for: fixture.closingToken))
        XCTAssertEqual(controller.activeWorkspace()?.id, fixture.localWorkspaceId)
        XCTAssertNotEqual(controller.workspaceManager.selectedManagedToken, fixture.remoteToken)
        XCTAssertNil(controller.intentLedger.openSameAppCloseProbe())
    }

    func testFocusingTheAppsOtherWindowFromAFloatStillFollowsItAfterTheProbe() throws {
        let fixture = try makeFixture()
        defer { stop(fixture) }
        let controller = fixture.controller

        let probeId = try observeRemoteFocus(in: fixture)
        controller.deadlineWheel.cancel(intentId: probeId)
        controller.axEventHandler.handleIntentExpired(probeId)
        controller.eventIntake.drainNow()

        XCTAssertNotNil(controller.workspaceManager.entry(for: fixture.closingToken))
        XCTAssertEqual(controller.activeWorkspace()?.id, fixture.remoteWorkspaceId)
        XCTAssertEqual(controller.workspaceManager.selectedManagedToken, fixture.remoteToken)
    }

    private struct Fixture {
        let controller: WMController
        let localWorkspaceId: WorkspaceDescriptor.ID
        let remoteWorkspaceId: WorkspaceDescriptor.ID
        let pid: pid_t
        let closingToken: WindowToken
        let remoteToken: WindowToken
    }

    private func makeFixture() throws -> Fixture {
        let controller = WindowAdmissionTestSupport.controller(prefix: "OmniHWWindowCloseFloatingFocusTests")
        controller.motionPolicy.animationsEnabled = false
        let manager = controller.workspaceManager
        let local = try XCTUnwrap(manager.workspaceId(for: "1", createIfMissing: true))
        let remote = try XCTUnwrap(manager.workspaceId(for: "2", createIfMissing: true))
        _ = manager.focusWorkspace(named: "1")
        controller.niriLayoutHandler.enableNiriLayout()
        controller.axEventHandler.windowInfoProvider = { _ in nil }

        let pid: pid_t = 953_001
        let tile = WindowToken(pid: 953_002, windowId: 953_101)
        let closing = WindowToken(pid: pid, windowId: 953_102)
        let remoteToken = WindowToken(pid: pid, windowId: 953_103)
        _ = addWindow(tile, to: local, mode: .tiling, controller: controller)
        _ = addWindow(closing, to: local, mode: .floating, controller: controller)
        let remoteAXRef = addWindow(remoteToken, to: remote, mode: .tiling, controller: controller)
        manager.updateFloatingGeometry(frame: CGRect(x: 400, y: 300, width: 600, height: 400), for: closing)
        let engine = try XCTUnwrap(controller.niriEngine)
        let tileNode = engine.addWindow(token: tile, to: local, afterSelection: nil)
        let remoteNode = engine.addWindow(token: remoteToken, to: remote, afterSelection: nil)
        var remoteViewport = manager.niriViewportState(for: remote)
        remoteViewport.selectedNodeId = remoteNode.id
        manager.updateNiriViewportState(remoteViewport, for: remote)

        let monitorId = manager.monitorId(for: local)
        _ = manager.commitWorkspaceSelection(
            nodeId: tileNode.id,
            focusedToken: closing,
            in: local,
            onMonitor: monitorId
        )
        XCTAssertTrue(manager.setManagedFocus(closing, in: local, onMonitor: monitorId))
        XCTAssertEqual(manager.selectedManagedToken, closing)

        controller.factResolver.factProvider = { observedPid in
            guard observedPid == pid else { return nil }
            return FocusedWindowFact(axRef: remoteAXRef, isFullscreen: false, isSystemModalSurface: false)
        }
        controller.hasStartedServices = true
        controller.eventIntake.open(sink: controller.eventInterpreter)
        return Fixture(
            controller: controller, localWorkspaceId: local, remoteWorkspaceId: remote,
            pid: pid, closingToken: closing, remoteToken: remoteToken
        )
    }

    private func observeRemoteFocus(in fixture: Fixture) throws -> IntentID {
        XCTAssertTrue(fixture.controller.axEventHandler.handleAppActivation(
            pid: fixture.pid, source: .focusedWindowChanged
        ))
        fixture.controller.eventIntake.drainNow()
        return try XCTUnwrap(fixture.controller.intentLedger.openSameAppCloseProbe()?.intent.id)
    }

    private func addWindow(
        _ token: WindowToken,
        to workspaceId: WorkspaceDescriptor.ID,
        mode: TrackedWindowMode,
        controller: WMController
    ) -> AXWindowRef {
        let axRef = WindowAdmissionTestSupport.axRef(for: token)
        _ = controller.workspaceManager.addWindow(
            axRef, pid: token.pid, windowId: token.windowId, to: workspaceId, mode: mode
        )
        return axRef
    }

    private func stop(_ fixture: Fixture) {
        fixture.controller.axEventHandler.resetManagedReplacementState()
        fixture.controller.eventIntake.close()
        fixture.controller.deadlineWheel.stop()
    }
}
