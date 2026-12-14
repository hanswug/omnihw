// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

struct WindowSnapshotBounds {
    let workArea: CGSize
    let cappedAxes: MonitorNeighborAxes
    let ruleLimit: CGSize
}

extension LayoutRefreshController {
    func ruleMinimumLimit(for snapshot: LayoutMonitorSnapshot, on monitor: Monitor) -> CGSize {
        guard let controller else { return snapshot.workingFrame.size }
        let gap = controller.innerGap(for: monitor, scale: snapshot.scale)
        let room = controller.niriWorkingFrame(snapshot.workingFrame, roomGapLimits: snapshot.roomGapLimits, gap: gap)
        return CGSize(width: max(1, room.width - 2 * gap), height: max(1, room.height - 2 * gap))
    }
}
