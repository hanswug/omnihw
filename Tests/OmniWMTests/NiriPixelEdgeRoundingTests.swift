// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriPixelEdgeRoundingTests: XCTestCase {
    private let monitorFrame = CGRect(x: 0, y: 0, width: 2400, height: 1200)
    private let displayId: CGDirectDisplayID = 9_301
    private let padding: CGFloat = 200
    private let gap: CGFloat = 11.5

    func testHalfPixelColumnsStayInsideTheWorkingArea() throws {
        let fixture = try makeFixture()
        let frames = try fixture.frames().sorted { $0.minX < $1.minX }
        let scale = try fixture.scale()

        let pixels = fixture.columns[0].cachedWidth * scale
        XCTAssertNotEqual(pixels.rounded(), pixels)
        XCTAssertEqual(frames[0].minX, padding)
        XCTAssertEqual(frames[1].minX - frames[0].maxX, gap)
        XCTAssertEqual(frames[1].maxX, monitorFrame.width - padding)
    }

    func testColumnWidthsStayFixedWhileTheViewScrolls() throws {
        let fixture = try makeFixture()
        let scale = try fixture.scale()
        let settled = try fixture.frames().map(\.width)

        fixture.controller.workspaceManager.withNiriViewportState(for: fixture.workspaceId) { state in
            state.viewOffset -= 1 / (4 * scale)
        }

        XCTAssertEqual(try fixture.frames().map(\.width), settled)
    }

    func testAColumnAtAFractionalPositionStartsOnTheWorkingArea() throws {
        let fixture = try makeFixture()
        try fixture.addWindow(id: 932)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        _ = engine.tickAllColumnAnimations(in: fixture.workspaceId, at: .infinity)
        let scale = try fixture.scale()
        let spans = fixture.columns.map(\.cachedWidth)
        let secondPosition = spans[0] + gap
        XCTAssertNotEqual((secondPosition * scale).rounded(), secondPosition * scale)

        let last = try XCTUnwrap(fixture.columns.last?.windowNodes.first)
        try fixture.select(last, column: fixture.columns.count - 1, viewOffset: -(spans[1] + gap) - gap)

        let frames = try fixture.frames().filter { $0.maxX > padding }.sorted { $0.minX < $1.minX }
        XCTAssertEqual(try XCTUnwrap(frames.first).minX, padding)
        XCTAssertEqual(try XCTUnwrap(frames.last).maxX, monitorFrame.width - padding)
        for (left, right) in zip(frames, frames.dropFirst()) {
            XCTAssertEqual(right.minX - left.maxX, gap)
        }
    }

    func testMovingFocusAcrossVisibleColumnsKeepsEverySettledFrame() throws {
        let fixture = try makeFixture()
        let scale = try fixture.scale()
        let secondPosition = fixture.columns[0].cachedWidth + gap
        XCTAssertNotEqual((secondPosition * scale).rounded(), secondPosition * scale)
        let settled = try fixture.frames()

        XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.right)), .executed)
        try fixture.settle()
        XCTAssertEqual(try fixture.frames(), settled)

        XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.left)), .executed)
        try fixture.settle()
        XCTAssertEqual(try fixture.frames(), settled)
    }

    func testFocusThatScrollsTheViewKeepsTheRowOnTheWorkingArea() throws {
        let fixture = try makeFixture()
        try fixture.addWindow(id: 932)
        try fixture.settle()
        let first = try XCTUnwrap(fixture.columns.first?.windowNodes.first)
        try fixture.select(first, column: 0, viewOffset: -gap)
        let start = try fixture.frames()

        for _ in 1 ..< fixture.columns.count {
            XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.right)), .executed)
            try fixture.settle()
        }
        let scrolled = try fixture.frames().filter { $0.maxX > padding && $0.minX < monitorFrame.width - padding }
            .sorted { $0.minX < $1.minX }
        XCTAssertEqual(try XCTUnwrap(scrolled.first).minX, padding)
        XCTAssertEqual(try XCTUnwrap(scrolled.last).maxX, monitorFrame.width - padding)
        for (left, right) in zip(scrolled, scrolled.dropFirst()) {
            XCTAssertEqual(right.minX - left.maxX, gap)
        }

        for _ in 1 ..< fixture.columns.count {
            XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.left)), .executed)
            try fixture.settle()
        }
        XCTAssertEqual(try fixture.frames(), start)
    }

    private func makeFixture() throws -> Fixture {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMNiriPixelEdgeRoundingTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.gaps.outerGapLeft = Double(padding)
        settings.gaps.outerGapRight = Double(padding)
        settings.gaps.outerGapTop = 0
        settings.gaps.outerGapBottom = 0
        settings.niri.edgeGaps = false
        let monitor = Monitor(
            id: .init(displayId: displayId),
            displayId: displayId,
            frame: monitorFrame,
            visibleFrame: monitorFrame,
            hasNotch: false,
            name: "Pixel"
        )
        settings.workspaces.configurations = [
            WorkspaceConfiguration(
                name: "1",
                monitorAssignment: .specificDisplay(OutputId(from: monitor)),
                layoutType: .niri
            )
        ]
        let controller = WMController(settings: settings)
        controller.motionPolicy.animationsEnabled = false
        controller.setGapSize(gap, publishChange: false)
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        controller.workspaceManager.applySettings()
        controller.niriLayoutHandler.enableNiriLayout()
        controller.syncMonitorsToNiriEngine()
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "1"))
        XCTAssertTrue(controller.workspaceManager.setActiveWorkspace(workspaceId, on: monitor.id))
        let fixture = Fixture(controller: controller, workspaceId: workspaceId, monitorId: monitor.id)
        for index in 0 ..< 2 {
            try fixture.addWindow(id: 930 + index)
        }
        let first = try XCTUnwrap(fixture.columns.first?.windowNodes.first)
        try fixture.select(first, column: 0, viewOffset: -gap)
        return fixture
    }
}

@MainActor
private final class Fixture {
    let controller: WMController
    let workspaceId: WorkspaceDescriptor.ID
    let monitorId: Monitor.ID
    var tokens: [WindowToken] = []

    init(controller: WMController, workspaceId: WorkspaceDescriptor.ID, monitorId: Monitor.ID) {
        self.controller = controller
        self.workspaceId = workspaceId
        self.monitorId = monitorId
    }

    var columns: [NiriContainer] {
        controller.niriEngine?.columns(in: workspaceId) ?? []
    }

    func scale() throws -> CGFloat {
        try XCTUnwrap(controller.niriEngine).displayScale(in: workspaceId)
    }

    func addWindow(id: Int) throws {
        tokens.append(controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid_t(id)), windowId: id),
            pid: pid_t(id),
            windowId: id,
            to: workspaceId
        ))
        _ = try frames()
    }

    func select(_ node: NiriWindow, column: Int, viewOffset: CGFloat) throws {
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: node.id,
            focusedToken: node.token,
            in: workspaceId,
            onMonitor: monitorId
        )
        controller.workspaceManager.withNiriViewportState(for: workspaceId) { state in
            state.activeColumnIndex = column
            state.viewOffset = viewOffset
            state.clearOffsetTransition()
        }
        try settle()
    }

    func settle() throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
        _ = controller.workspaceManager.animationDriver.tick(in: workspaceId, at: .infinity)
    }

    func frames() throws -> [CGRect] {
        let plans = controller.workspaceManager.withBatchedLayoutBuild {
            controller.niriLayoutHandler.layoutWithNiriEngine(activeWorkspaces: [workspaceId])
        }
        let plan = try XCTUnwrap(plans.first { $0.workspaceId == workspaceId })
        let engine = try XCTUnwrap(controller.niriEngine)
        return try tokens.map { token in
            if let frame = plan.diff.frameChanges.first(where: { $0.token == token })?.frame {
                return frame
            }
            return try XCTUnwrap(engine.findNode(for: token, in: workspaceId)?.renderedFrame)
        }
    }
}
