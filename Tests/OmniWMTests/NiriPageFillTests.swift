// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriPageFillTests: XCTestCase {
    private let monitorFrame = CGRect(x: 0, y: 0, width: 3840, height: 2160)
    private let displayId: CGDirectDisplayID = 9_304
    private let gap: CGFloat = 8

    func testEveryPageFillsTheWorkingAreaIncludingTheShortLastPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let pages = evenPages(columnCount: fixture.tokens.count, visibleCount: visibleCount)
        XCTAssertEqual(pages.count, 2)
        for page in pages {
            XCTAssertEqual(try fixture.filledSpan(of: page), try fixture.workingSpan(), accuracy: fixture.pixel)
        }
    }

    func testWithOneVisibleContainerEveryColumnFillsTheWorkingArea() throws {
        let fixture = try makeFixture(visibleCount: 1, windowCount: 3)
        for index in fixture.tokens.indices {
            XCTAssertEqual(
                try fixture.filledSpan(of: index ..< index + 1), try fixture.workingSpan(), accuracy: fixture.pixel
            )
        }
    }

    func testAfterAWindowChangeTheViewStartsAtTheFocusedColumnsPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let pageStart = try XCTUnwrap(try fixture.frames()[fixture.tokens[0]]).minX
        let focused = visibleCount
        for _ in 0 ..< focused {
            XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.right)), .executed)
            try fixture.settle()
        }

        try fixture.addWindow(id: 960)
        try fixture.settle()

        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let active = fixture.controller.workspaceManager.niriViewportState(for: fixture.workspaceId).activeColumnIndex
        XCTAssertEqual(active, focused)
        let firstOfPage = engine.columns(in: fixture.workspaceId)[active / visibleCount * visibleCount]
        let token = try XCTUnwrap(firstOfPage.windowNodes.first?.token)
        XCTAssertEqual(try XCTUnwrap(try fixture.frames()[token]).minX, pageStart, accuracy: fixture.pixel)
    }

    func testBalanceGivesTheColumnsOfEveryPageTheSameWidth() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        try fixture.focusColumn(visibleCount)

        fixture.controller.niriLayoutHandler.balanceSizes()
        try fixture.settle()

        let widths = engine.columns(in: fixture.workspaceId).map(\.settledWidth)
        for page in evenPages(columnCount: fixture.tokens.count, visibleCount: visibleCount) {
            let pageWidths = widths[page]
            let first = try XCTUnwrap(pageWidths.first)
            for width in pageWidths {
                XCTAssertEqual(width, first, accuracy: fixture.pixel)
            }
        }
    }

    func testTwoPassesInARowLeaveEveryWidthUnchanged() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 5)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let filled = engine.columns(in: fixture.workspaceId).map(\.settledWidth)
        try fixture.settle()
        try fixture.settle()
        XCTAssertEqual(engine.columns(in: fixture.workspaceId).map(\.settledWidth), filled)
    }

    func testOnceSettledOnlyTheCurrentPagesColumnsAreShown() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let firstPage = 0 ..< visibleCount
        XCTAssertEqual(try fixture.shownColumns(), Array(firstPage))

        try fixture.focusColumn(visibleCount)
        try fixture.addWindow(id: 960)
        try fixture.settle()

        let columnCount = try XCTUnwrap(fixture.controller.niriEngine).columns(in: fixture.workspaceId).count
        XCTAssertEqual(try fixture.shownColumns(), Array(visibleCount ..< columnCount))
    }

    func testAPageThatCannotFillLeavesAHoleRatherThanShowingTheNextPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let maximum = try fixture.workingSpan() / CGFloat(visibleCount + 1)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let firstPage = engine.columns(in: fixture.workspaceId).prefix(visibleCount)
        for token in firstPage.flatMap({ $0.windowNodes.map(\.token) }) {
            fixture.controller.workspaceManager.setCachedConstraints(
                WindowSizeConstraints(
                    minSize: CGSize(width: 1, height: 1), maxSize: CGSize(width: maximum, height: 0), isFixed: false
                ),
                for: token
            )
        }
        try fixture.settle()
        fixture.controller.niriLayoutHandler.balanceSizes()
        try fixture.settle()

        XCTAssertLessThan(try fixture.filledSpan(of: 0 ..< visibleCount), try fixture.workingSpan() - maximum / 2)
        XCTAssertEqual(try fixture.shownColumns(), Array(0 ..< visibleCount))
    }

    private func evenPages(columnCount: Int, visibleCount: Int) -> [Range<Int>] {
        stride(from: 0, to: columnCount, by: visibleCount).map { $0 ..< min($0 + visibleCount, columnCount) }
    }

    private func makeFixture(visibleCount: Int, windowCount: Int) throws -> PageFillFixture {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMNiriPageFillTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.niri.visibleContainerCount = visibleCount
        settings.niri.fitToVisibleContainerCount = true
        settings.niri.shrinkToFit = true
        settings.niri.defaultContainerPrimarySpan = 0.4
        let monitor = Monitor(
            id: .init(displayId: displayId), displayId: displayId, frame: monitorFrame, visibleFrame: monitorFrame,
            hasNotch: false, name: "Page Fill"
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
        controller.applyPersistedSettings(settings, startServices: false)
        controller.syncMonitorsToNiriEngine()
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "1"))
        XCTAssertTrue(controller.workspaceManager.setActiveWorkspace(workspaceId, on: monitor.id))
        let fixture = PageFillFixture(controller: controller, workspaceId: workspaceId, monitor: monitor)
        for index in 0 ..< windowCount {
            try fixture.addWindow(id: 950 + index)
        }
        try fixture.focusColumn(0)
        controller.niriLayoutHandler.balanceSizes()
        try fixture.settle()
        return fixture
    }
}

@MainActor
private final class PageFillFixture {
    let controller: WMController
    let workspaceId: WorkspaceDescriptor.ID
    let monitor: Monitor
    var tokens: [WindowToken] = []

    init(controller: WMController, workspaceId: WorkspaceDescriptor.ID, monitor: Monitor) {
        self.controller = controller
        self.workspaceId = workspaceId
        self.monitor = monitor
    }

    var pixel: CGFloat {
        1 / (controller.niriEngine?.displayScale(in: workspaceId) ?? 1)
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

    func focusColumn(_ index: Int) throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        let window = try XCTUnwrap(engine.columns(in: workspaceId)[index].windowNodes.first)
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: window.id, focusedToken: window.token, in: workspaceId, onMonitor: monitor.id
        )
        controller.workspaceManager.withNiriViewportState(for: workspaceId) { state in
            state.activeColumnIndex = index
            state.clearOffsetTransition()
        }
        try settle()
    }

    func settle() throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        _ = try frames()
        _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
        _ = controller.workspaceManager.animationDriver.tick(in: workspaceId, at: .infinity)
        _ = try frames()
    }

    func shownColumns() throws -> [Int] {
        let columns = try XCTUnwrap(controller.niriEngine).columns(in: workspaceId)
        return columns.indices.filter { !columns[$0].isParked }
    }

    func workingSpan() throws -> CGFloat {
        controller.niriInteractionGeometry(for: monitor).workingFrame.width
    }

    func filledSpan(of page: Range<Int>) throws -> CGFloat {
        let engine = try XCTUnwrap(controller.niriEngine)
        let columns = engine.columns(in: workspaceId)[page]
        let innerGap = controller.niriInteractionGeometry(for: monitor).innerGap
        return columns.map(\.settledWidth).reduce(0, +) + CGFloat(columns.count + 1) * innerGap
    }

    func frames() throws -> [WindowToken: CGRect] {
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
