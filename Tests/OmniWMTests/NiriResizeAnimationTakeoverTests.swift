// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
@testable import OmniWM
import XCTest

final class NiriResizeAnimationTakeoverTests: NiriInteractionTestCase {
    private struct Fixture {
        let controller: WMController
        let engine: NiriLayoutEngine
        let workspaceId: WorkspaceDescriptor.ID
        let monitor: Monitor
        let window: NiriWindow
        let column: NiriContainer
        let rawSpan: CGFloat
        let clickedFrame: CGRect
    }

    @MainActor
    func testLeadingResizeCapturesViewportOffsetAfterGestureSettlement() async throws {
        let fixture = try makeFixture()
        let handler = fixture.controller.mouseEventHandler
        let driver = fixture.controller.workspaceManager.animationDriver
        handler.tapInputs.gesturePhase = .committed
        handler.state.activeGestureMode = .columnScroll
        handler.state.lockedGestureContext = .init(
            workspaceId: fixture.workspaceId, monitorId: fixture.monitor.id,
            fingerCount: 3, columnScrollCandidate: true, columnScrollAxis: .horizontal,
            workspaceAxis: nil, overviewAction: nil, windowGestureTarget: nil,
            startLocation: .zero, contactSession: nil
        )
        handler.state.viewportGestureSessionID = driver.beginGesture(
            in: fixture.workspaceId, isTrackpad: true, timestamp: 100
        )
        driver.updateGesture(
            in: fixture.workspaceId, delta: 80, timestamp: 100,
            isTrackpad: true, viewportWidth: AnimationDriver.gestureWorkingAreaMovement
        )
        let oldOffset = fixture.controller.workspaceManager.niriViewportState(for: fixture.workspaceId).viewOffset
        let liveOffset = try XCTUnwrap(driver.liveViewOffset(in: fixture.workspaceId, semanticOffset: oldOffset))
        XCTAssertNotEqual(liveOffset, oldOffset)
        let start = CGPoint(x: fixture.clickedFrame.minX + 1, y: fixture.clickedFrame.midY)

        XCTAssertTrue(beginResize(fixture, at: start))

        let resize = try XCTUnwrap(fixture.engine.interactiveResize)
        XCTAssertEqual(try XCTUnwrap(resize.originalViewOffset), liveOffset)
        XCTAssertEqual(
            fixture.controller.workspaceManager.niriViewportState(for: fixture.workspaceId).viewOffset,
            liveOffset
        )
        XCTAssertFalse(driver.hasMotion(in: fixture.workspaceId))
        await WindowAdmissionTestSupport.drainLayoutRefreshes(fixture.controller)
    }

    @MainActor
    private func beginResize(_ fixture: Fixture, at location: CGPoint) -> Bool {
        fixture.controller.workspaceManager.withEngineMutationScope(in: fixture.workspaceId) {
            fixture.controller.mouseEventHandler.beginNiriResize(
                window: fixture.window, engine: fixture.engine,
                wsId: fixture.workspaceId, at: location, source: .mouse(.right)
            )
        }
    }

    @MainActor
    private func makeFixture() throws -> Fixture {
        let controller = WindowAdmissionTestSupport.controller(prefix: "NiriResizeAnimationTakeoverTests")
        controller.settings.niri.visibleContainerCount = 3
        controller.settings.niri.fitToVisibleContainerCount = true
        controller.settings.niri.defaultContainerPrimarySpan = nil
        let monitor = Monitor(
            id: .init(displayId: 51_061), displayId: 51_061,
            frame: CGRect(x: 0, y: 0, width: 1200, height: 900),
            visibleFrame: CGRect(x: 0, y: 0, width: 1200, height: 900),
            hasNotch: false, name: "Niri Resize Takeover"
        )
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(for: "1", createIfMissing: true))
        let engine = NiriLayoutEngine(visibleContainerCount: 3)
        engine.defaultContainerPrimarySpan = nil
        controller.niriEngine = engine
        controller.syncMonitorsToNiriEngine()
        let geometry = controller.niriInteractionGeometry(for: monitor)
        let window = controller.workspaceManager.withEngineMutationScope(in: workspaceId) {
            let first = addWindow(engine, pid: 51_061, to: workspaceId)
            _ = addWindow(engine, pid: 51_061, windowId: 2, to: workspaceId, after: first)
            for projected in engine.projectedColumns(in: workspaceId) {
                projected.column.cachedWidth = engine.rawProjectedPrimarySpan(
                    for: projected, workingFrame: geometry.workingFrame,
                    gap: geometry.innerGap, orientation: .horizontal
                )
            }
            engine.animationClock = AnimationClock(time: 100)
            engine.resolvePrimaryContainerSpans(
                in: workspaceId, workingFrame: geometry.workingFrame,
                gaps: geometry.innerGap, orientation: .horizontal, motion: .enabled
            )
            return first
        }
        let frames = engine.calculateLayoutWithVisibility(
            state: controller.workspaceManager.niriViewportState(for: workspaceId),
            workspaceId: workspaceId, monitorFrame: geometry.workingFrame,
            gaps: (geometry.innerGap, geometry.innerGap), orientation: .horizontal, animationTime: 100
        ).frames
        let column = try XCTUnwrap(engine.findColumn(containing: window, in: workspaceId))
        return try Fixture(
            controller: controller, engine: engine, workspaceId: workspaceId, monitor: monitor,
            window: window, column: column,
            rawSpan: column.cachedWidth, clickedFrame: XCTUnwrap(frames[window.token])
        )
    }
}
