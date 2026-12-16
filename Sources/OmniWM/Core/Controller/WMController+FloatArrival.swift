// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension WMController {
    func nudgeArrivingFloat(
        _ token: WindowToken,
        frame: CGRect,
        in workspaceId: WorkspaceDescriptor.ID
    ) -> CGRect {
        guard let area = area(for: workspaceId)?.workingFrame else { return frame }
        let nudged = Self.nudged(frame, into: area)
        guard nudged != frame else { return frame }
        workspaceManager.updateFloatingGeometry(
            frame: nudged,
            for: token,
            referenceMonitor: workspaceManager.monitor(for: workspaceId)
        )
        return nudged
    }

    static func nudged(_ frame: CGRect, into area: CGRect) -> CGRect {
        let width = min(frame.width, area.width)
        let height = min(frame.height, area.height)
        let x = min(max(frame.minX, area.minX), area.maxX - width)
        let y = min(max(frame.minY, area.minY), area.maxY - height)
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
