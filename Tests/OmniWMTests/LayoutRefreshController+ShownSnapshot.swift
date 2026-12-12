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
