// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
@testable import OmniWM
import XCTest

@MainActor
final class WorkspaceAreaTests: XCTestCase {
    func testTwoDisplaysKeepTheirOwnCachedAreas() {
        let controller = makeController()
        let left = makeMonitor(displayId: 95_811, x: 0)
        let right = makeMonitor(displayId: 95_812, x: 1000)
        let leftFrames = controller.layoutFrames(for: left, scale: 2, source: .display)
        let rightFrames = controller.layoutFrames(for: right, scale: 2, source: .display)
        XCTAssertEqual(controller.cachedAreaLayouts.count, 2)
        XCTAssertEqual(
            controller.layoutFrames(for: left, scale: 2, source: .display).workingFrame,
            leftFrames.workingFrame
        )
        XCTAssertEqual(controller.cachedAreaLayouts.count, 2)
        XCTAssertEqual(controller.cachedMonitorLayout?.key.monitor, left)
        XCTAssertEqual(
            controller.layoutFrames(for: right, scale: 2, source: .display).workingFrame,
            rightFrames.workingFrame
        )
        XCTAssertEqual(controller.cachedMonitorLayout?.key.monitor, right)
    }

    func testASettingsChangeDropsTheStaleAreasAndInvalidationClearsAll() {
        let controller = makeController()
        let left = makeMonitor(displayId: 95_811, x: 0)
        let right = makeMonitor(displayId: 95_812, x: 1000)
        _ = controller.layoutFrames(for: left, scale: 2, source: .display)
        _ = controller.layoutFrames(for: right, scale: 2, source: .display)
        let gap = 13.0
        controller.settings.gaps.outerGapLeft = gap
        XCTAssertEqual(
            controller.layoutFrames(for: left, scale: 2, source: .display).workingFrame.minX,
            left.visibleFrame.minX + gap
        )
        XCTAssertEqual(controller.cachedAreaLayouts.count, 1)
        controller.invalidateAreaCache()
        XCTAssertNil(controller.cachedMonitorLayout)
        XCTAssertTrue(controller.cachedAreaLayouts.isEmpty)
    }

    func testWithoutPresetsTheWorkspaceAreaIsTheDisplayArea() throws {
        let controller = makeController()
        let monitor = makeMonitor(displayId: 95_813, x: 0)
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        controller.settings.gaps.outerGapLeft = 9
        controller.settings.gaps.outerGapTop = 21
        let workspace = try XCTUnwrap(controller.workspaceManager.activeWorkspace(on: monitor.id)?.id)
        let byWorkspace = try XCTUnwrap(controller.area(for: workspace))
        let shown = controller.area(shownOn: monitor)
        let scale = controller.backingScaleFactor(for: monitor)
        let display = controller.layoutFrames(for: monitor, scale: scale, source: .display)
        for area in [byWorkspace, shown] {
            XCTAssertEqual(area.workingFrame, display.workingFrame)
            XCTAssertEqual(area.frames.fullscreenLayoutFrame, display.fullscreenLayoutFrame)
            XCTAssertEqual(area.frames.borderSafeFillFrame, display.borderSafeFillFrame)
            XCTAssertEqual(area.niriWorkingFrame, controller.shownNiriWorkingFrame(on: monitor))
            XCTAssertEqual(area.innerGap, controller.innerGap(for: monitor))
            XCTAssertEqual(area.monitorId, monitor.id)
        }
        let geometry = controller.shownNiriGeometry(on: monitor)
        XCTAssertEqual(shown.niriInteractionGeometry.workingFrame, geometry.workingFrame)
        XCTAssertEqual(shown.niriInteractionGeometry.innerGap, geometry.innerGap)
        XCTAssertEqual(shown.niriInteractionGeometry.scale, geometry.scale)
    }

    private func makeMonitor(displayId: CGDirectDisplayID, x: CGFloat) -> Monitor {
        let frame = CGRect(x: x, y: 0, width: 1000, height: 800)
        return Monitor(
            id: .init(displayId: displayId), displayId: displayId,
            frame: frame, visibleFrame: frame, hasNotch: false, name: "Area Test \(displayId)"
        )
    }

    private func makeController() -> WMController {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("WorkspaceAreaTests-\(UUID())")
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let settings = SettingsStore(
            persistence: SettingsFilePersistence(
                directory: root.appendingPathComponent("config"), startWatching: false, deferSaves: false
            ),
            runtimeState: RuntimeStateStore(directory: root.appendingPathComponent("state"), deferSaves: false),
            autosaveEnabled: false
        )
        settings.borders.focusFeedback = .off
        settings.workspaceBar.enabled = false
        settings.gaps.outerGapLeft = 0
        settings.gaps.outerGapRight = 0
        settings.gaps.outerGapTop = 0
        settings.gaps.outerGapBottom = 0
        return WMController(settings: settings)
    }
}
