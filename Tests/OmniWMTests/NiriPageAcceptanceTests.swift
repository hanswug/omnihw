// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriPageAcceptanceTests: XCTestCase {
    private let monitorFrame = CGRect(x: 0, y: 0, width: 3840, height: 2160)
    private let displayId: CGDirectDisplayID = 9_302
    private let sideGap: CGFloat = 640
    private let gap: CGFloat = 8
    private let visibleCount = 3
    private let windowCount = 5
    private let wideMinimum: CGFloat = 980
    private let wideIndex = 3
    private let pending = "Part 1 task 4 (pages) keeps settled columns inside the working area"

    func testFocusMovesKeepEverySettledColumnInsideTheWorkingArea() throws {
        let fixture = try makeFixture()
        var crossings = try fixture.crossings(at: "start", inside: workingRange)
        for direction in Array(repeating: Direction.right, count: windowCount - 1)
            + Array(repeating: Direction.left, count: windowCount - 1)
        {
            XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(direction)), .executed)
            try fixture.settle()
            crossings += try fixture.crossings(at: "after focus \(direction)", inside: workingRange)
        }
        XCTAssertEqual(crossings, [])
    }

    func testFullSpanKeepsEverySettledColumnInsideTheWorkingArea() throws {
        let fixture = try makeFixture()
        for _ in 0 ..< 2 {
            XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.right)), .executed)
            try fixture.settle()
        }
        let fullSpan = HotkeyCommand.sizing(.toggleContainerFullPrimarySpan)
        var crossings: [String] = []
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(fullSpan), .executed)
        try fixture.settle()
        crossings += try fixture.crossings(at: "full span on", inside: workingRange)
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.right)), .executed)
        try fixture.settle()
        crossings += try fixture.crossings(at: "focus away from full span", inside: workingRange)
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.left)), .executed)
        try fixture.settle()
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(fullSpan), .executed)
        try fixture.settle()
        crossings += try fixture.crossings(at: "full span off", inside: workingRange)
        XCTExpectFailure(pending) {
            XCTAssertEqual(crossings, [])
        }
    }

    private var workingRange: ClosedRange<CGFloat> {
        (monitorFrame.minX + sideGap) ... (monitorFrame.maxX - sideGap)
    }

    private func makeFixture() throws -> Fixture {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMNiriPageAcceptanceTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.gaps.outerGapLeft = Double(sideGap)
        settings.gaps.outerGapRight = Double(sideGap)
        settings.gaps.outerGapTop = 0
        settings.gaps.outerGapBottom = 0
        settings.niri.edgeGaps = false
        settings.niri.visibleContainerCount = visibleCount
        settings.niri.fitToVisibleContainerCount = true
        settings.niri.shrinkToFit = true
        settings.niri.defaultContainerPrimarySpan = 0.5
        settings.niri.centerFocusedColumn = .never
        settings.niri.edgePeekPercent = 0
        let monitor = Monitor(
            id: .init(displayId: displayId),
            displayId: displayId,
            frame: monitorFrame,
            visibleFrame: monitorFrame,
            hasNotch: false,
            name: "Pages"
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
        for index in 0 ..< windowCount {
            try fixture.addWindow(id: 950 + index)
        }
        controller.workspaceManager.setCachedConstraints(
            WindowSizeConstraints(minSize: CGSize(width: wideMinimum, height: 1), maxSize: .zero, isFixed: false),
            for: fixture.tokens[wideIndex]
        )
        try fixture.focusFirstColumn()
        controller.niriLayoutHandler.balanceSizes()
        try fixture.settle()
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

    func addWindow(id: Int) throws {
        tokens.append(controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid_t(id)), windowId: id),
            pid: pid_t(id),
            windowId: id,
            to: workspaceId
        ))
        _ = try frames()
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
        _ = try frames()
        _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
        _ = controller.workspaceManager.animationDriver.tick(in: workspaceId, at: .infinity)
    }

    func crossings(at step: String, inside working: ClosedRange<CGFloat>) throws -> [String] {
        let frames = try frames()
        let engine = try XCTUnwrap(controller.niriEngine)
        var crossings: [String] = []
        let display = try XCTUnwrap(controller.workspaceManager.monitor(for: workspaceId)).frame
        let parkingAnchor: CGFloat = 1
        for (index, column) in engine.columns(in: workspaceId).enumerated() {
            for window in column.windowNodes {
                guard let frame = frames[window.token],
                      frame.intersection(display).width > parkingAnchor
                else { continue }
                if frame.minX < working.lowerBound || frame.maxX > working.upperBound {
                    crossings.append("\(step): column \(index + 1) at \(frame.minX)–\(frame.maxX)")
                }
            }
        }
        return crossings
    }

    private func frames() throws -> [WindowToken: CGRect] {
        let plans = controller.workspaceManager.withBatchedLayoutBuild {
            controller.niriLayoutHandler.layoutWithNiriEngine(activeWorkspaces: [workspaceId])
        }
        let plan = try XCTUnwrap(plans.first { $0.workspaceId == workspaceId })
        let engine = try XCTUnwrap(controller.niriEngine)
        var result: [WindowToken: CGRect] = [:]
        for token in tokens {
            result[token] = plan.diff.frameChanges.first(where: { $0.token == token })?.frame
                ?? engine.findNode(for: token, in: workspaceId)?.renderedFrame
        }
        return result
    }
}
