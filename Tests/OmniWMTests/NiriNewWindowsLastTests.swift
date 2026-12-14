// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriNewWindowsLastTests: XCTestCase {
    private let monitorFrame = CGRect(x: 0, y: 0, width: 3840, height: 2160)
    private let displayId: CGDirectDisplayID = 9_314
    private let gap: CGFloat = 8
    private let visibleCount = 3
    private let windowCount = 5
    private let firstWindowId = 9_140

    func testANewWindowOpensAtTheEndAndLeavesTheFirstPageAlone() throws {
        let fixture = try makeFixture()
        let before = try fixture.columnTokens()
        let firstPage = try fixture.frames(of: Array(before.prefix(visibleCount)))

        let opened = try fixture.addWindow(id: firstWindowId + windowCount)
        try fixture.settle()

        XCTAssertEqual(try fixture.columnTokens(), before + [opened])
        XCTAssertEqual(try fixture.frames(of: Array(before.prefix(visibleCount))), firstPage)
    }

    func testAWindowTiledAgainOpensAtTheEnd() throws {
        let fixture = try makeFixture()
        let manager = fixture.controller.workspaceManager
        let floated = fixture.tokens[1]

        XCTAssertTrue(manager.setWindowMode(.floating, for: floated))
        try fixture.settle()
        let rest = try fixture.columnTokens()
        XCTAssertFalse(rest.contains(floated))
        try fixture.focusFirstColumn()
        XCTAssertTrue(manager.setWindowMode(.tiling, for: floated))
        try fixture.settle()

        XCTAssertEqual(try fixture.columnTokens(), rest + [floated])
    }

    private func makeFixture() throws -> NewWindowsFixture {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("NiriNewWindowsLastTests-\(UUID().uuidString)", isDirectory: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let settings = SettingsStore(
            persistence: SettingsFilePersistence(
                directory: root.appendingPathComponent("config", isDirectory: true),
                startWatching: false,
                deferSaves: false
            ),
            runtimeState: RuntimeStateStore(
                directory: root.appendingPathComponent("state", isDirectory: true),
                deferSaves: false
            ),
            autosaveEnabled: false
        )
        settings.borders.focusFeedback = .off
        settings.workspaceBar.enabled = false
        settings.gaps.size = Double(gap)
        settings.niri.visibleContainerCount = visibleCount
        settings.niri.fitToVisibleContainerCount = true
        let monitor = Monitor(
            id: .init(displayId: displayId), displayId: displayId,
            frame: monitorFrame, visibleFrame: monitorFrame, hasNotch: false, name: "New Windows"
        )
        settings.workspaces.configurations = [
            WorkspaceConfiguration(
                name: "1", monitorAssignment: .specificDisplay(OutputId(from: monitor)), layoutType: .niri
            )
        ]
        let controller = WMController(settings: settings)
        controller.motionPolicy.animationsEnabled = false
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        controller.workspaceManager.applySettings()
        controller.niriLayoutHandler.enableNiriLayout()
        controller.updateNiriConfig(visibleContainerCount: visibleCount, shrinkToFit: true)
        controller.syncMonitorsToNiriEngine()
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "1"))
        XCTAssertTrue(controller.workspaceManager.setActiveWorkspace(workspaceId, on: monitor.id))
        addTeardownBlock { controller.layoutRefreshController.resetState() }
        let fixture = NewWindowsFixture(controller: controller, workspaceId: workspaceId, monitorId: monitor.id)
        for index in 0 ..< windowCount {
            _ = try fixture.addWindow(id: firstWindowId + index)
        }
        try fixture.focusFirstColumn()
        return fixture
    }
}

@MainActor
private final class NewWindowsFixture {
    let controller: WMController
    let workspaceId: WorkspaceDescriptor.ID
    let monitorId: Monitor.ID
    var tokens: [WindowToken] = []

    init(controller: WMController, workspaceId: WorkspaceDescriptor.ID, monitorId: Monitor.ID) {
        self.controller = controller
        self.workspaceId = workspaceId
        self.monitorId = monitorId
    }

    func addWindow(id: Int) throws -> WindowToken {
        let token = controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid_t(id)), windowId: id),
            pid: pid_t(id),
            windowId: id,
            to: workspaceId
        )
        tokens.append(token)
        _ = try layout()
        return token
    }

    func focusFirstColumn() throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        let first = try XCTUnwrap(engine.columns(in: workspaceId).first?.windowNodes.first)
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: first.id,
            focusedToken: first.token,
            in: workspaceId,
            onMonitor: monitorId
        )
        controller.workspaceManager.withNiriViewportState(for: workspaceId) { state in
            state.activeColumnIndex = 0
            state.clearOffsetTransition()
        }
        try settle()
    }

    func settle() throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        _ = try layout()
        _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
        _ = controller.workspaceManager.animationDriver.tick(in: workspaceId, at: .infinity)
        _ = try layout()
    }

    func columnTokens() throws -> [WindowToken] {
        try XCTUnwrap(controller.niriEngine).columns(in: workspaceId).compactMap { $0.windowNodes.first?.token }
    }

    func frames(of tokens: [WindowToken]) throws -> [CGRect] {
        let engine = try XCTUnwrap(controller.niriEngine)
        return try tokens.map { try XCTUnwrap(engine.findNode(for: $0, in: workspaceId)?.renderedFrame) }
    }

    private func layout() throws -> [WorkspaceLayoutPlan] {
        controller.workspaceManager.withBatchedLayoutBuild {
            controller.niriLayoutHandler.layoutWithNiriEngine(activeWorkspaces: [workspaceId])
        }
    }
}
