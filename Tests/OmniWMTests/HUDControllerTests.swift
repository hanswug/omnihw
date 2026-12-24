// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class HUDControllerTests: XCTestCase {
    private let display = CGRect(x: -1069, y: 1112, width: 3840, height: 2160)

    func testTheHUDSitsInTheMiddleOfTheGivenDisplay() throws {
        let registry = OwnedWindowRegistry(surfaceCoordinator: SurfaceCoordinator())
        let hud = HUDController(ownedWindowRegistry: registry, sleep: { _ in })
        defer { hud.destroy() }

        hud.show(.joinWhenVCFull(.tabbed), on: display, motion: .disabled, source: source())

        let panel = try XCTUnwrap(registry.visibleWindows(kind: .hud).first as? NSPanel)
        XCTAssertEqual(panel.frame.size, HUDController.size)
        XCTAssertEqual(panel.frame.midX, display.midX, accuracy: 0.5)
        XCTAssertEqual(panel.frame.midY, display.midY, accuracy: 0.5)
        XCTAssertEqual(panel.frame, HUDController.panelFrame(on: display))
    }

    func testDismissesWhenTheHoldEnds() async throws {
        let sleeper = HUDManualSleeper()
        let registry = OwnedWindowRegistry(surfaceCoordinator: SurfaceCoordinator())
        let hud = HUDController(ownedWindowRegistry: registry, sleep: { try await sleeper.sleep(for: $0) })
        defer {
            hud.destroy()
            sleeper.resumeAll()
        }
        let shownFrom = source()
        hud.show(.focusFeedback(.dim), on: display, motion: .disabled, source: shownFrom)
        let panel = try XCTUnwrap(registry.visibleWindows(kind: .hud).first as? NSPanel)
        let dismissalTask = try XCTUnwrap(hud.dismissalTask)
        XCTAssertTrue(panel.isVisible)
        XCTAssertEqual(hud.source, shownFrom)
        XCTAssertEqual(hud.message, .focusFeedback(.dim))

        sleeper.resumeNext()
        await dismissalTask.value

        XCTAssertFalse(panel.isVisible)
        XCTAssertNil(hud.source)
        XCTAssertNil(hud.message)
    }

    func testAnOldFadeKeepsTheReplacementVisible() async throws {
        let sleeper = HUDManualSleeper()
        let registry = OwnedWindowRegistry(surfaceCoordinator: SurfaceCoordinator())
        let hud = HUDController(ownedWindowRegistry: registry, sleep: { try await sleeper.sleep(for: $0) })
        defer {
            hud.destroy()
            sleeper.resumeAll()
        }
        hud.show(.columnMode(isTabbed: true, columnId: NodeId()), on: display, motion: .enabled, source: source())
        let firstGeneration = hud.generation
        let firstDismissalTask = try XCTUnwrap(hud.dismissalTask)
        sleeper.resumeNext()
        await firstDismissalTask.value

        let second = source()
        hud.show(.columnMode(isTabbed: false, columnId: NodeId()), on: display, motion: .enabled, source: second)
        let replacement = try XCTUnwrap(registry.visibleWindows(kind: .hud).first as? NSPanel)
        hud.finishFade(generation: firstGeneration)

        XCTAssertTrue(replacement.isVisible)
        XCTAssertGreaterThan(replacement.alphaValue, 0.99)
        XCTAssertEqual(hud.source, second)

        hud.finishFade(generation: hud.generation)
        XCTAssertFalse(replacement.isVisible)
        XCTAssertNil(hud.source)
    }

    func testShowHUDUsesTheWorkspacesDisplayAndRespectsTheSwitch() throws {
        let controller = WindowAdmissionTestSupport.controller(prefix: "HUDControllerTests")
        let monitor = Monitor(
            id: .init(displayId: 840_101), displayId: 840_101, frame: display, visibleFrame: display,
            hasNotch: false, name: "HUD"
        )
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        let workspace = try XCTUnwrap(controller.workspaceManager.workspaceId(for: "1", createIfMissing: true))
        XCTAssertTrue(controller.workspaceManager.setActiveWorkspace(workspace, on: monitor.id))
        defer { controller.hud.destroy() }

        controller.settings.hud = false
        controller.showHUD(.joinWhenVCFull(.tabbed), in: workspace)
        XCTAssertNil(controller.hud.message)

        controller.settings.hud = true
        controller.showHUD(.joinWhenVCFull(.tabbed), in: workspace)
        XCTAssertEqual(controller.hud.message, .joinWhenVCFull(.tabbed))
        XCTAssertEqual(controller.hud.source, .init(workspaceId: workspace, monitorId: monitor.id))
        let panel = try XCTUnwrap(controller.ownedWindowRegistry.visibleWindows(kind: .hud).first as? NSPanel)
        XCTAssertEqual(panel.frame, HUDController.panelFrame(on: monitor.frame))
    }

    private func source() -> HUDController.Source {
        HUDController.Source(workspaceId: UUID(), monitorId: Monitor.ID(displayId: 840_100))
    }
}

@MainActor
private final class HUDManualSleeper {
    private var permits = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func sleep(for _: Duration) async throws {
        try Task.checkCancellation()
        if permits > 0 {
            permits -= 1
        } else {
            await withCheckedContinuation { continuation in
                waiters.append(continuation)
            }
        }
        try Task.checkCancellation()
    }

    func resumeNext() {
        if waiters.isEmpty {
            permits += 1
        } else {
            waiters.removeFirst().resume()
        }
    }

    func resumeAll() {
        for waiter in waiters {
            waiter.resume()
        }
        waiters.removeAll()
    }
}
