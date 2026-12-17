// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension WMController {
    func placeArrivingFloat(
        _ token: WindowToken,
        frame: CGRect,
        in workspaceId: WorkspaceDescriptor.ID
    ) -> CGRect {
        guard let area = area(for: workspaceId)?.workingFrame else { return frame }
        let placed = Self.arrivalFrame(frame, in: area, centersEvery: settings.centerFloatingWindow.newWindows)
        guard placed != frame else { return frame }
        workspaceManager.updateFloatingGeometry(
            frame: placed,
            for: token,
            referenceMonitor: workspaceManager.monitor(for: workspaceId)
        )
        return placed
    }

    static func arrivalFrame(_ frame: CGRect, in area: CGRect, centersEvery: Bool) -> CGRect {
        if !centersEvery, area.contains(frame) { return frame }
        return floatingFrame(.center, size: frame.size, in: area)
    }
}
