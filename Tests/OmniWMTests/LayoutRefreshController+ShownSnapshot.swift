// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

@testable import OmniWM
import XCTest

@MainActor
extension LayoutRefreshController {
    func shownSnapshot(on monitor: Monitor) -> LayoutMonitorSnapshot {
        guard let controller else {
            XCTFail("The refresh controller has no WMController")
            return LayoutMonitorSnapshot(
                monitorId: monitor.id, displayId: monitor.displayId, frame: monitor.frame,
                visibleFrame: monitor.visibleFrame, workingFrame: monitor.visibleFrame,
                fullscreenLayoutFrame: monitor.visibleFrame, scale: 2, orientation: monitor.autoOrientation
            )
        }
        return controller.area(shownOn: monitor).snapshot(on: monitor)
    }
}

@MainActor
extension WMController {
    func shownWorkingFrame(on monitor: Monitor) -> CGRect {
        area(shownOn: monitor).workingFrame
    }

    func shownNiriWorkingFrame(on monitor: Monitor) -> CGRect {
        area(shownOn: monitor).niriWorkingFrame
    }

    func shownNiriGeometry(on monitor: Monitor) -> NiriInteractionGeometry {
        area(shownOn: monitor).niriInteractionGeometry
    }

    func shownNiriGeometry(on monitor: Monitor, scale: CGFloat) -> NiriInteractionGeometry {
        let source = areaSource(for: workspaceManager.activeWorkspace(on: monitor.id)?.id, on: monitor)
        let frames = layoutFrames(for: monitor, scale: scale, source: source)
        let gap = innerGap(for: monitor, scale: scale)
        return NiriInteractionGeometry(
            workingFrame: niriWorkingFrame(frames.workingFrame, roomGapLimits: frames.roomGapLimits, gap: gap),
            innerGap: gap,
            scale: scale
        )
    }
}

@MainActor
extension WMController {
    func shownFrames(on monitor: Monitor) -> MonitorLayoutFrames {
        area(shownOn: monitor).frames
    }
}
