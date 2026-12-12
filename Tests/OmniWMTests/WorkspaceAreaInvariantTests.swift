// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class WorkspaceAreaInvariantTests: XCTestCase {
    private let monitorFrame = CGRect(x: 0, y: 0, width: 2400, height: 1200)
    private let displayId: CGDirectDisplayID = 9_321
    private let padding: CGFloat = 20
    private let presetPadding: CGFloat = 200
    private let gap: CGFloat = 10

    func testEachWorkspaceLaysOutInItsOwnArea() throws {
        let fixture = try makeFixture()
        try fixture.show("1")
        let roomy = try fixture.addWindow(id: 941, to: "1")
        try fixture.show("2")
        let plain = try fixture.addWindow(id: 942, to: "2")
        XCTAssertEqual(try fixture.frame(of: plain, in: "2").minX, monitorFrame.minX + padding)
        try fixture.show("1")
        let frame = try fixture.frame(of: roomy, in: "1")
        XCTAssertEqual(frame.minX, monitorFrame.minX + presetPadding)
        XCTAssertEqual(frame.maxX, monitorFrame.maxX - presetPadding)
    }

    func testAWorkspaceSwitchKeepsTheWidthsOfTheWorkspaceLeftBehind() throws {
        let fixture = try makeFixture()
        try fixture.show("1")
        let roomy = try fixture.addWindow(id: 943, to: "1")
        let shownWidth = try fixture.frame(of: roomy, in: "1").width
        XCTAssertEqual(shownWidth, monitorFrame.width - 2 * presetPadding)
        try fixture.show("2")
        _ = try fixture.addWindow(id: 944, to: "2")
        let hidden = try fixture.layout(["1", "2"])
        XCTAssertEqual(try fixture.width(of: roomy, in: "1", plans: hidden), shownWidth)
    }

    func testAWindowMovedToAWorkspaceWithAnotherAreaTakesThatArea() throws {
        let fixture = try makeFixture()
        try fixture.show("1")
        _ = try fixture.addWindow(id: 945, to: "1")
        try fixture.show("2")
        let moved = try fixture.addWindow(id: 946, to: "2")
        try fixture.focus(moved, in: "2")
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(.workspace(.moveTo(0))), .executed)
        try fixture.show("1")
        let frames = try fixture.frames(in: "1")
        XCTAssertFalse(frames.isEmpty)
        for frame in frames {
            XCTAssertGreaterThanOrEqual(frame.minX, monitorFrame.minX + presetPadding)
            XCTAssertLessThanOrEqual(frame.maxX, monitorFrame.maxX - presetPadding)
        }
    }

    func testAHiddenDwindleWorkspaceKeepsAnAnimationTargetBuiltForItsArea() throws {
        let fixture = try makeFixture(roomyLayout: .dwindle)
        let workspaceId = try fixture.workspace("1")
        let controller = fixture.controller
        controller.enableDwindleLayout()
        let handler = controller.dwindleLayoutHandler
        let engine = try XCTUnwrap(controller.dwindleEngine)
        let snapshot = controller.area(for: workspaceId, on: fixture.monitor).snapshot(on: fixture.monitor)
        let geometry = handler.geometryContext(
            monitor: snapshot, settings: controller.resolvedDwindleSettings(for: fixture.monitor)
        )
        XCTAssertTrue(handler.canAcceptAnimationTarget(
            .clear(engineIdentifier: ObjectIdentifier(engine), geometry: geometry), workspaceId: workspaceId,
            monitor: snapshot
        ))
    }

    func testTheFocusFrameCacheSlotHoldsTheShownWorkspaceArea() throws {
        let fixture = try makeFixture()
        try fixture.show("1")
        _ = try fixture.addWindow(id: 947, to: "1")
        let workspaceId = try fixture.workspace("1")
        let slot = try XCTUnwrap(fixture.controller.cachedMonitorLayout)
        XCTAssertEqual(slot.key.source, fixture.controller.areaSource(for: workspaceId))
        XCTAssertEqual(slot.value.workingFrame, fixture.controller.area(for: workspaceId).map(\.workingFrame))
    }

    private func makeFixture(roomyLayout: LayoutType = .niri) throws -> Fixture {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMWorkspaceAreaInvariantTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.borders.enabled = false
        settings.workspaceBar.enabled = false
        settings.gaps.size = Double(gap)
        settings.gaps.outerGapLeft = Double(padding)
        settings.gaps.outerGapRight = Double(padding)
        settings.gaps.outerGapTop = Double(padding)
        settings.gaps.outerGapBottom = Double(padding)
        settings.niri.edgeGaps = false
        settings.gaps.fullscreenUsesOuterGaps = true
        let monitor = Monitor(
            id: .init(displayId: displayId), displayId: displayId,
            frame: monitorFrame, visibleFrame: monitorFrame, hasNotch: false, name: "Area"
        )
        let output = OutputId(from: monitor)
        settings.workspaces.configurations = [
            WorkspaceConfiguration(name: "1", monitorAssignment: .specificDisplay(output), layoutType: roomyLayout),
            WorkspaceConfiguration(name: "2", monitorAssignment: .specificDisplay(output), layoutType: .niri)
        ]
        let controller = WMController(settings: settings)
        controller.motionPolicy.animationsEnabled = false
        controller.setGapSize(gap, publishChange: false)
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        controller.workspaceManager.applySettings()
        controller.niriLayoutHandler.enableNiriLayout()
        controller.syncMonitorsToNiriEngine()
        let fixture = Fixture(controller: controller, monitor: monitor)
        let base = settings.gaps.resolved(for: monitor)
        controller.workspaceAreaSources[try fixture.workspace("1")] = .outerGaps(ResolvedGapSettings(
            innerGap: base.innerGap,
            outerGapLeft: presetPadding,
            outerGapRight: presetPadding,
            outerGapTop: base.outerGapTop,
            outerGapBottom: base.outerGapBottom,
            fullscreenUsesOuterGaps: base.fullscreenUsesOuterGaps
        ))
        return fixture
    }
}

@MainActor
private final class Fixture {
    let controller: WMController
    let monitor: Monitor

    init(controller: WMController, monitor: Monitor) {
        self.controller = controller
        self.monitor = monitor
    }

    func workspace(_ name: String) throws -> WorkspaceDescriptor.ID {
        try XCTUnwrap(controller.workspaceManager.workspaceId(named: name))
    }

    func show(_ name: String) throws {
        XCTAssertTrue(controller.workspaceManager.setActiveWorkspace(try workspace(name), on: monitor.id))
    }

    func addWindow(id: Int, to name: String) throws -> WindowToken {
        let token = controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid_t(id)), windowId: id),
            pid: pid_t(id),
            windowId: id,
            to: try workspace(name)
        )
        _ = try layout([name])
        return token
    }

    func focus(_ token: WindowToken, in name: String) throws {
        let workspaceId = try workspace(name)
        let node = try XCTUnwrap(controller.niriEngine?.findNode(for: token, in: workspaceId))
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: node.id, focusedToken: token, in: workspaceId, onMonitor: monitor.id
        )
        _ = controller.workspaceManager.setManagedFocus(token, in: workspaceId, onMonitor: monitor.id)
        try settle(workspaceId)
    }

    func settle(_ workspaceId: WorkspaceDescriptor.ID) throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
        _ = controller.workspaceManager.animationDriver.tick(in: workspaceId, at: .infinity)
    }

    func layout(_ names: [String]) throws -> [WorkspaceLayoutPlan] {
        let ids = try Set(names.map { try workspace($0) })
        let plans = controller.workspaceManager.withBatchedLayoutBuild {
            controller.niriLayoutHandler.layoutWithNiriEngine(activeWorkspaces: ids)
        }
        for id in ids {
            try settle(id)
        }
        return plans
    }

    func width(of token: WindowToken, in name: String, plans: [WorkspaceLayoutPlan]) throws -> CGFloat {
        let workspaceId = try workspace(name)
        let plan = plans.first { $0.workspaceId == workspaceId }
        if let frame = plan?.diff.frameChanges.first(where: { $0.token == token })?.frame {
            return frame.width
        }
        return try XCTUnwrap(controller.niriEngine?.findNode(for: token, in: workspaceId)?.renderedFrame).width
    }

    func frame(of token: WindowToken, in name: String) throws -> CGRect {
        let workspaceId = try workspace(name)
        let plans = try layout([name])
        let plan = plans.first { $0.workspaceId == workspaceId }
        if let frame = plan?.diff.frameChanges.first(where: { $0.token == token })?.frame {
            return frame
        }
        return try XCTUnwrap(controller.niriEngine?.findNode(for: token, in: workspaceId)?.renderedFrame)
    }

    func frames(in name: String) throws -> [CGRect] {
        let workspaceId = try workspace(name)
        _ = try layout([name])
        let engine = try XCTUnwrap(controller.niriEngine)
        return engine.columns(in: workspaceId).flatMap(\.windowNodes).compactMap(\.renderedFrame)
    }
}
