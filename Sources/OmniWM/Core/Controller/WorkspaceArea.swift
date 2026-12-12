// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

struct WorkspaceArea {
    let monitorId: Monitor.ID
    let displayId: CGDirectDisplayID
    let frames: MonitorLayoutFrames
    let niriWorkingFrame: CGRect
    let innerGap: CGFloat
    let scale: CGFloat

    var workingFrame: CGRect {
        frames.workingFrame
    }

    var niriInteractionGeometry: NiriInteractionGeometry {
        NiriInteractionGeometry(workingFrame: niriWorkingFrame, innerGap: innerGap, scale: scale)
    }

    func snapshot(on monitor: Monitor, orientation: Monitor.Orientation? = nil) -> LayoutMonitorSnapshot {
        LayoutMonitorSnapshot(
            monitorId: monitorId,
            displayId: displayId,
            frame: monitor.frame,
            visibleFrame: monitor.visibleFrame,
            workingFrame: frames.workingFrame,
            borderSafeFillFrame: frames.borderSafeFillFrame,
            fullscreenLayoutFrame: frames.fullscreenLayoutFrame,
            roomGapLimits: frames.roomGapLimits,
            scale: scale,
            orientation: orientation ?? monitor.autoOrientation
        )
    }
}
