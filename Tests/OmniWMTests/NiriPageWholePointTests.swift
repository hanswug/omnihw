// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriPageWholePointTests: XCTestCase {
    private let monitorFrame = CGRect(x: 0, y: 0, width: 1710, height: 1112)
    private let displayId: CGDirectDisplayID = 9_331
    private let padding: CGFloat = 8
    private let gap: CGFloat = 8

    func testEverySpanTheCycleReachesKeepsEveryEdgeOnAWholePoint() throws {
        for chosenIndex in [1, 0] {
            let fixture = try makeFixture()
            try fixture.focus(column: chosenIndex)
            var seen: [[CGRect]] = []
            for step in 1 ... 6 {
                XCTAssertEqual(
                    fixture.controller.commandHandler.performCommand(.sizing(.cycleWindowPrimarySpanForward)),
                    .executed
                )
                let frames = try fixture.settledVisibleFrames()
                seen.append(frames)
                assertWholePointPage(frames, context: "column \(chosenIndex), step \(step)")
            }
            XCTAssertTrue(seen.contains { $0.count == 2 && $0[0].width != $0[1].width }, "\(seen)")
        }
    }

    private func assertWholePointPage(_ frames: [CGRect], context: String) {
        for frame in frames {
            XCTAssertEqual(frame.minX, frame.minX.rounded(), "\(context): \(frames)")
            XCTAssertEqual(frame.maxX, frame.maxX.rounded(), "\(context): \(frames)")
        }
        guard let first = frames.first, let last = frames.last else { return XCTFail(context) }
        XCTAssertEqual(first.minX, monitorFrame.minX + padding, "\(context): \(frames)")
        XCTAssertEqual(last.maxX, monitorFrame.maxX - padding, "\(context): \(frames)")
        for (left, right) in zip(frames, frames.dropFirst()) {
            XCTAssertEqual(right.minX - left.maxX, gap, "\(context): \(frames)")
        }
    }

    private func makeFixture() throws -> Fixture {
        let controller = try makeController()
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "1"))
        let fixture = Fixture(controller: controller, workspaceId: workspaceId, monitorId: .init(displayId: displayId))
        XCTAssertTrue(controller.workspaceManager.setActiveWorkspace(workspaceId, on: fixture.monitorId))
        for id in 961 ... 962 {
            fixture.tokens.append(controller.workspaceManager.addWindow(
                AXWindowRef(element: AXUIElementCreateApplication(pid_t(id)), windowId: id),
                pid: pid_t(id), windowId: id, to: workspaceId
            ))
            _ = try fixture.settledVisibleFrames()
        }
        return fixture
    }

    private func makeController() throws -> WMController {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMNiriPageWholePointTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.gaps.outerGapTop = Double(padding)
        settings.gaps.outerGapBottom = Double(padding)
        settings.gaps.fullscreenUsesOuterGaps = true
        settings.niri.edgeGaps = false
        settings.niri.visibleContainerCount = 2
        settings.niri.shrinkToFit = true
        let monitor = Monitor(
            id: .init(displayId: displayId), displayId: displayId,
            frame: monitorFrame, visibleFrame: monitorFrame, hasNotch: false, name: "Whole"
        )
        settings.workspaces.configurations = [
            WorkspaceConfiguration(
                name: "1", monitorAssignment: .specificDisplay(OutputId(from: monitor)), layoutType: .niri
            )
        ]
        let controller = WMController(settings: settings)
        controller.motionPolicy.animationsEnabled = false
        controller.setGapSize(gap, publishChange: false)
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        controller.workspaceManager.applySettings()
        controller.niriLayoutHandler.enableNiriLayout()
        controller.syncMonitorsToNiriEngine()
        controller.updateNiriConfig(
            visibleContainerCount: 2, defaultContainerPrimarySpan: .some(nil), shrinkToFit: true
        )
        return controller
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

    func focus(column index: Int) throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        let node = try XCTUnwrap(engine.columns(in: workspaceId)[index].windowNodes.first)
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: node.id, focusedToken: node.token, in: workspaceId, onMonitor: monitorId
        )
        _ = controller.workspaceManager.setManagedFocus(node.token, in: workspaceId, onMonitor: monitorId)
        _ = try settledVisibleFrames()
    }

    func settledVisibleFrames() throws -> [CGRect] {
        let engine = try XCTUnwrap(controller.niriEngine)
        var plans: [WorkspaceLayoutPlan] = []
        for _ in 0 ..< 6 {
            plans = controller.workspaceManager.withBatchedLayoutBuild {
                controller.niriLayoutHandler.layoutWithNiriEngine(activeWorkspaces: [workspaceId])
            }
            _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
            _ = controller.workspaceManager.animationDriver.tick(in: workspaceId, at: .infinity)
        }
        let plan = plans.first { $0.workspaceId == workspaceId }
        let frames = try tokens.map { token in
            if let frame = plan?.diff.frameChanges.first(where: { $0.token == token })?.frame { return frame }
            return try XCTUnwrap(engine.findNode(for: token, in: workspaceId)?.renderedFrame)
        }
        let working = CGRect(x: 0, y: 0, width: 1710, height: 1112)
        return frames.filter { $0.minX >= working.minX && $0.maxX <= working.maxX }.sorted { $0.minX < $1.minX }
    }
}
