// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriShrinkToFitTests: XCTestCase {
    private let monitorFrame = CGRect(x: 0, y: 0, width: 2400, height: 1200)
    private let padding: CGFloat = 200
    private let gap: CGFloat = 10

    func testNeighbourFillsTheRestWithoutChangingItsSpec() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        let neighbour = fixture.columns[1]
        let spec = neighbour.width
        let preset = neighbour.presetWidthIdx

        XCTAssertTrue(fixture.setSpan(.setProportion(70), on: 0))
        fixture.settle()

        let resized = fixture.raw(0.7)
        XCTAssertEqual(fixture.columns[0].cachedWidth, resized)
        XCTAssertEqual(
            neighbour.cachedWidth,
            fixture.available(2) - resized,
            accuracy: CGFloat.rounding(operations: 4, at: fixture.span)
        )
        XCTAssertEqual(neighbour.width, spec)
        XCTAssertEqual(neighbour.presetWidthIdx, preset)
        XCTAssertNotNil(neighbour.fittedWidth)

        let frames = try fixture.frames()
        let pixel = 1 / fixture.scale
        XCTAssertEqual(frames[0].minX, padding, accuracy: pixel)
        XCTAssertEqual(frames[1].maxX, monitorFrame.width - padding, accuracy: pixel)
    }

    func testTheCycleSizeKeyStillFitsTheNeighbour() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        fixture.settle()
        let neighbour = fixture.columns[1]
        let before = fixture.columns[0].cachedWidth

        fixture.controller.niriLayoutHandler.cycleSize(forward: true)
        fixture.settle()

        XCTAssertGreaterThan(fixture.columns[0].cachedWidth, before)
        XCTAssertNotNil(neighbour.fittedWidth)
        let frames = try fixture.frames()
        let pixel = 1 / fixture.scale
        XCTAssertEqual(frames[0].minX, padding, accuracy: pixel)
        XCTAssertEqual(frames[1].maxX, monitorFrame.width - padding, accuracy: pixel)
    }

    func testResizingTheFocusedRightColumnSettlesInsideTheWorkingArea() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        try fixture.focus(1)

        XCTAssertTrue(fixture.setSpan(.setProportion(30), on: 1))
        fixture.settle()

        let frames = try fixture.frames()
        let pixel = 1 / fixture.scale
        XCTAssertEqual(frames[0].minX, padding, accuracy: pixel)
        XCTAssertEqual(frames[1].maxX, monitorFrame.width - padding, accuracy: pixel)
    }

    func testFullWidthNeighbourComesBack() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        XCTAssertTrue(fixture.controller.niriLayoutHandler.toggleContainerFullPrimarySpan(
            target: .window(fixture.handles[1])
        ))
        fixture.settle()
        XCTAssertTrue(fixture.setSpan(.setProportion(70), on: 0))
        fixture.settle()
        let neighbour = fixture.columns[1]
        XCTAssertTrue(neighbour.isFullWidth)

        try fixture.addWindow()
        fixture.settle()

        XCTAssertTrue(neighbour.isFullWidth)
        XCTAssertEqual(neighbour.cachedWidth, fixture.raw(1))
    }

    func testNeighbourIsRefittedWhenTheGapsChange() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        XCTAssertTrue(fixture.setSpan(.setProportion(70), on: 0))
        fixture.settle()
        let neighbour = fixture.columns[1]
        let spec = neighbour.width

        let changedGap = 2 * gap
        fixture.controller.setGapSize(changedGap, publishChange: false)
        fixture.settle()

        XCTAssertEqual(fixture.gap, changedGap)
        XCTAssertEqual(neighbour.width, spec)
        let frames = try fixture.frames()
        let pixel = 1 / fixture.scale
        XCTAssertEqual(frames[0].minX, padding, accuracy: pixel)
        XCTAssertEqual(frames[1].minX - frames[0].maxX, fixture.gap, accuracy: pixel)
        XCTAssertEqual(frames[1].maxX, monitorFrame.width - padding, accuracy: pixel)
    }

    func testNeighbourMaximumIsRespected() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        let share = fixture.available(2) - fixture.raw(0.3)
        let maximum = share / 2
        fixture.constrain(1, minimum: 1, maximum: maximum)

        XCTAssertTrue(fixture.setSpan(.setProportion(30), on: 0))
        fixture.settle()

        XCTAssertEqual(fixture.columns[1].cachedWidth, maximum)
        XCTAssertEqual(fixture.columns[0].cachedWidth, fixture.raw(0.3))
    }

    func testNeighbourPackingIsRespected() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        let share = fixture.available(2) - fixture.raw(0.7)
        let packed = share + 2 * gap
        fixture.pack(1, requested: share, observed: packed)

        XCTAssertTrue(fixture.setSpan(.setProportion(70), on: 0))
        fixture.settle()

        XCTAssertEqual(fixture.columns[1].cachedWidth, packed)
        XCTAssertEqual(
            fixture.columns[0].cachedWidth,
            fixture.available(2) - packed,
            accuracy: CGFloat.rounding(operations: 4, at: fixture.span)
        )
    }

    func testPresetCyclingPastANeighbourCapParksItAndTheWrapBringsItBack() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        let column = fixture.columns[0]
        XCTAssertEqual(column.presetWidthIdx, 1)
        let neighbourMinimum = fixture.available(2) - fixture.raw(0.6)
        fixture.constrain(1, minimum: neighbourMinimum, maximum: 0)

        XCTAssertTrue(fixture.cycle(on: 0))
        fixture.settle()
        XCTAssertEqual(column.presetWidthIdx, 2)
        XCTAssertTrue(fixture.columns[1].isParked)

        XCTAssertTrue(fixture.cycle(on: 0))
        fixture.settle()
        XCTAssertEqual(column.presetWidthIdx, 0)
        XCTAssertFalse(fixture.columns[1].isParked)
        XCTAssertEqual(
            column.cachedWidth,
            fixture.raw(1.0 / 3),
            accuracy: fixture.wholePoint
        )
    }

    func testThreeColumnsShareTheChangeAroundTheMiddleOne() throws {
        let fixture = try makeFixture(shrinkToFit: false)
        fixture.controller.settings.niri.visibleContainerCount = 3
        fixture.controller.updateNiriConfig(visibleContainerCount: 3)
        try fixture.addWindow()
        for index in 0 ..< 3 {
            XCTAssertTrue(fixture.setSpan(.setProportion(100.0 / 3), onColumn: index))
        }
        try fixture.focus(column: 0)
        fixture.controller.settings.niri.shrinkToFit = true
        fixture.controller.updateNiriConfig(shrinkToFit: true)

        XCTAssertTrue(fixture.setSpan(.setProportion(50), onColumn: 1))
        fixture.settle()

        let columns = fixture.columns
        let share = (fixture.available(3) - fixture.raw(0.5)) / 2
        XCTAssertEqual(columns[1].cachedWidth, fixture.raw(0.5))
        XCTAssertEqual(columns[0].cachedWidth, share, accuracy: fixture.wholePoint)
        XCTAssertEqual(columns[2].cachedWidth, share, accuracy: fixture.wholePoint)
        let frames = try fixture.frames()
        let pixel = 1 / fixture.scale
        XCTAssertEqual(frames[0].minX, padding, accuracy: pixel)
        XCTAssertEqual(frames[2].maxX, monitorFrame.width - padding, accuracy: pixel)
    }

    func testNeighbourIsRefittedAfterARotationAndBack() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        let neighbour = fixture.columns[1]
        let spec = neighbour.width
        XCTAssertTrue(fixture.setSpan(.setProportion(70), on: 0))
        fixture.settle()
        XCTAssertNotNil(neighbour.fittedWidth)

        for frame in [CGRect(x: 0, y: 0, width: monitorFrame.height, height: monitorFrame.width), monitorFrame] {
            let monitor = Monitor(
                id: fixture.monitor.id, displayId: 1, frame: frame, visibleFrame: frame,
                hasNotch: false, name: "Main"
            )
            fixture.controller.workspaceManager.applyMonitorConfigurationChange([monitor])
            fixture.controller.syncMonitorsToNiriEngine()
            fixture.settle()
        }

        XCTAssertEqual(neighbour.width, spec)
        let frames = try fixture.frames()
        let pixel = 1 / fixture.scale
        XCTAssertEqual(frames[0].minX, padding, accuracy: pixel)
        XCTAssertEqual(frames[1].minX - frames[0].maxX, fixture.gap, accuracy: pixel)
        XCTAssertEqual(frames[1].maxX, monitorFrame.width - padding, accuracy: pixel)
    }

    func testTabbedNeighbourFillsTheRest() throws {
        let fixture = try makeFixture(shrinkToFit: true)
        try fixture.addWindow()
        try fixture.focus(column: 1)
        XCTAssertTrue(fixture.controller.niriLayoutHandler.consumeWindowIntoColumn(
            containing: try fixture.handle(ofColumn: 1)
        ).didMutate)
        XCTAssertTrue(fixture.controller.niriLayoutHandler.toggleColumnTabbed(
            target: .window(try fixture.handle(ofColumn: 1))
        ))
        try fixture.focus(column: 0)
        XCTAssertEqual(fixture.columns.count, 2)
        XCTAssertTrue(fixture.columns[1].isTabbed)

        XCTAssertTrue(fixture.setSpan(.setProportion(70), onColumn: 0))
        fixture.settle()

        XCTAssertNotNil(fixture.columns[1].fittedWidth)
        let frames = try fixture.frames()
        let pixel = 1 / fixture.scale
        XCTAssertEqual(frames[0].minX, padding, accuracy: pixel)
        XCTAssertEqual(frames[1].maxX, monitorFrame.width - padding, accuracy: pixel)
    }

    func testPortraitNeighbourFillsTheRest() throws {
        let fixture = try makeFixture(shrinkToFit: true, portrait: true)
        let neighbour = fixture.columns[1]
        let spec = neighbour.height

        XCTAssertTrue(fixture.setSpan(.setProportion(70), onColumn: 0))
        fixture.settle()

        XCTAssertEqual(neighbour.height, spec)
        XCTAssertNotNil(neighbour.fittedHeight)
        let frames = try fixture.frames()
        let pixel = 1 / fixture.scale
        let portrait = CGRect(x: 0, y: 0, width: monitorFrame.height, height: monitorFrame.width)
        XCTAssertEqual(frames.map(\.minY).min() ?? 0, padding, accuracy: pixel)
        XCTAssertEqual(frames.map(\.maxY).max() ?? 0, portrait.height - padding, accuracy: pixel)
    }

    func testSettingDefaultsOffAndRoundTrips() throws {
        var legacy = SettingsExport.defaults()
        legacy.niri.shrinkToFit = nil
        let settings = NiriSettings()
        settings.shrinkToFit = true
        settings.apply(
            try SettingsLuauFixture.decode(SettingsLuauDocument.initialSource(legacy)).niri,
            baseline: .defaults()
        )
        XCTAssertFalse(settings.shrinkToFit)

        var export = SettingsExport.defaults()
        export.niri.shrinkToFit = true
        let decoded = try SettingsLuauFixture.decode(SettingsLuauDocument.initialSource(export))
        XCTAssertEqual(decoded, export)
        settings.apply(decoded.niri, baseline: .defaults())
        XCTAssertTrue(settings.shrinkToFit)
        XCTAssertEqual(settings.export(), decoded.niri)
    }

    func testColumnModeMessageCentersOnTheResizedColumn() throws {
        let fixture = try makeFixture(shrinkToFit: false, singleWindowFill: true)
        let controller = fixture.controller
        let handler = controller.niriLayoutHandler
        defer { controller.columnModeToast.destroy() }
        let column = try XCTUnwrap(fixture.columns.first)
        XCTAssertEqual(fixture.columns.count, 1)
        for tabbed in [true, false, true, false] {
            let before = try XCTUnwrap(column.renderedFrame)
            let generation = controller.columnModeToast.generation
            XCTAssertTrue(handler.toggleColumnTabbed(target: .focused))
            XCTAssertEqual(controller.columnModeToast.generation, generation)
            XCTAssertEqual(column.isTabbed, tabbed)
            fixture.settle()
            handler.followColumnMessage(in: fixture.workspaceId)
            let after = try XCTUnwrap(column.renderedFrame)
            XCTAssertNotEqual(after.midX, before.midX)
            XCTAssertEqual(controller.columnModeToast.message, .columnMode(isTabbed: tabbed, columnId: column.id))
            XCTAssertEqual(controller.columnModeToast.generation, generation + 1)
            let panel = try XCTUnwrap(
                controller.ownedWindowRegistry.visibleWindows(kind: .columnModeToast).first as? NSPanel
            )
            XCTAssertTrue(panel.isVisible)
            XCTAssertEqual(panel.frame.midX, after.midX, accuracy: 1 / panel.backingScaleFactor)
        }
    }

    func testColumnModeMessageTracksTheToggledColumnWithoutRestarting() throws {
        let fixture = try makeFixture(shrinkToFit: false)
        let controller = fixture.controller
        let handler = controller.niriLayoutHandler
        defer { controller.columnModeToast.destroy() }
        let column = try XCTUnwrap(fixture.columns.first)
        let before = try XCTUnwrap(column.renderedFrame)
        XCTAssertTrue(handler.toggleColumnTabbed(target: .focused))
        fixture.settle()
        handler.followColumnMessage(in: fixture.workspaceId)
        let panel = try XCTUnwrap(
            controller.ownedWindowRegistry.visibleWindows(kind: .columnModeToast).first as? NSPanel
        )
        XCTAssertEqual(panel.frame.midX, before.midX, accuracy: 1 / panel.backingScaleFactor)
        let generation = controller.columnModeToast.generation
        try fixture.focus(column: 1)
        XCTAssertTrue(fixture.setSpan(.setProportion(40), onColumn: 0))
        fixture.settle()
        handler.followColumnMessage(in: fixture.workspaceId)
        let after = try XCTUnwrap(column.renderedFrame)
        XCTAssertNotEqual(before.midX, after.midX)
        XCTAssertEqual(panel.frame.midX, after.midX, accuracy: 1 / panel.backingScaleFactor)
        XCTAssertEqual(controller.columnModeToast.generation, generation)
    }

    func testNewActionCancelsThePendingColumnModeMessage() throws {
        let fixture = try makeFixture(shrinkToFit: false, singleWindowFill: true)
        let controller = fixture.controller
        let handler = controller.niriLayoutHandler
        defer { controller.columnModeToast.destroy() }
        XCTAssertTrue(handler.toggleColumnTabbed(target: .focused))
        controller.noteUserAction()
        fixture.settle()
        handler.followColumnMessage(in: fixture.workspaceId)
        XCTAssertNil(handler.pendingColumnMessage)
        XCTAssertNil(controller.columnModeToast.message)
    }

    private func makeFixture(
        shrinkToFit: Bool,
        portrait: Bool = false,
        singleWindowFill: Bool = false
    ) throws -> Fixture {
        let frame = portrait
            ? CGRect(x: 0, y: 0, width: monitorFrame.height, height: monitorFrame.width)
            : monitorFrame
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMNiriShrinkToFitTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.gaps.outerGapLeft = portrait ? 0 : Double(padding)
        settings.gaps.outerGapRight = portrait ? 0 : Double(padding)
        settings.gaps.outerGapTop = portrait ? Double(padding) : 0
        settings.gaps.outerGapBottom = portrait ? Double(padding) : 0
        settings.niri.edgeGaps = false
        settings.niri.visibleContainerCount = 2
        settings.niri.shrinkToFit = shrinkToFit
        if singleWindowFill {
            settings.niri.singleWindowFit = .fullScreen
            settings.niri.defaultContainerPrimarySpan = 0.5
            settings.niri.alwaysCenterSingleColumn = false
            settings.niri.centerFocusedColumn = .never
        }
        let monitor = Monitor(
            id: .init(displayId: 1),
            displayId: 1,
            frame: frame,
            visibleFrame: frame,
            hasNotch: false,
            name: "Main"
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
        controller.updateNiriConfig(shrinkToFit: shrinkToFit)
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "1"))
        XCTAssertTrue(controller.workspaceManager.setActiveWorkspace(workspaceId, on: monitor.id))
        let fixture = Fixture(controller: controller, monitor: monitor, workspaceId: workspaceId)
        try fixture.addWindow()
        if !singleWindowFill { try fixture.addWindow() }
        let engine = try XCTUnwrap(controller.niriEngine)
        let first = try XCTUnwrap(engine.findNode(for: fixture.tokens[0], in: workspaceId))
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: first.id,
            focusedToken: fixture.tokens[0],
            in: workspaceId,
            onMonitor: monitor.id
        )
        controller.workspaceManager.withNiriViewportState(for: workspaceId) { state in
            state.activeColumnIndex = 0
            state.viewOffset = -gap
            state.clearOffsetTransition()
        }
        fixture.settle()
        return fixture
    }
}

@MainActor
private final class Fixture {
    let controller: WMController
    let monitor: Monitor
    let workspaceId: WorkspaceDescriptor.ID
    private(set) var tokens: [WindowToken] = []

    init(controller: WMController, monitor: Monitor, workspaceId: WorkspaceDescriptor.ID) {
        self.controller = controller
        self.monitor = monitor
        self.workspaceId = workspaceId
    }

    var engine: NiriLayoutEngine {
        controller.niriEngine!
    }

    var columns: [NiriContainer] {
        engine.columns(in: workspaceId)
    }

    var handles: [WindowHandle] {
        tokens.compactMap { controller.workspaceManager.handle(for: $0) }
    }

    var gap: CGFloat {
        controller.shownNiriGeometry(on: monitor).innerGap
    }

    var wholePoint: CGFloat {
        1
    }

    var span: CGFloat {
        controller.shownNiriGeometry(on: monitor).workingFrame.width
    }

    var scale: CGFloat {
        engine.displayScale(in: workspaceId)
    }

    func raw(_ proportion: CGFloat) -> CGFloat {
        (span - gap) * proportion - gap
    }

    func available(_ columnCount: Int) -> CGFloat {
        span - CGFloat(columnCount + 1) * gap
    }

    func addWindow() throws {
        let index = tokens.count
        let token = controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid_t(890 + index)), windowId: 890 + index),
            pid: pid_t(890 + index),
            windowId: 890 + index,
            to: workspaceId
        )
        tokens.append(token)
        _ = try frames()
    }

    func handle(ofColumn index: Int) throws -> WindowHandle {
        let token = try XCTUnwrap(columns[index].windowNodes.first?.token)
        return try XCTUnwrap(controller.workspaceManager.handle(for: token))
    }

    func setSpan(_ change: NiriSizeChange, onColumn index: Int) -> Bool {
        guard let handle = try? handle(ofColumn: index) else { return false }
        return controller.niriLayoutHandler.setContainerPrimarySpan(change, target: .window(handle))
    }

    func focus(column index: Int) throws {
        let token = try XCTUnwrap(columns[index].windowNodes.first?.token)
        try focus(token: token, columnIndex: index)
    }

    func focus(_ index: Int) throws {
        try focus(token: tokens[index], columnIndex: index)
    }

    private func focus(token: WindowToken, columnIndex index: Int) throws {
        let node = try XCTUnwrap(engine.findNode(for: token, in: workspaceId))
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: node.id,
            focusedToken: token,
            in: workspaceId,
            onMonitor: monitor.id
        )
        let leading = columns.prefix(index).reduce(CGFloat(0)) { $0 + $1.settledWidth + gap }
        controller.workspaceManager.withNiriViewportState(for: workspaceId) { state in
            state.activeColumnIndex = index
            state.viewOffset = -leading - gap
            state.clearOffsetTransition()
        }
        settle()
    }

    func setSpan(_ change: NiriSizeChange, on index: Int) -> Bool {
        controller.niriLayoutHandler.setContainerPrimarySpan(change, target: .window(handles[index]))
    }

    func cycle(on index: Int) -> Bool {
        controller.niriLayoutHandler.cycleContainerPrimarySpan(forward: true, target: .window(handles[index]))
    }

    func constrain(_ index: Int, minimum: CGFloat, maximum: CGFloat) {
        controller.workspaceManager.setCachedConstraints(
            WindowSizeConstraints(
                minSize: CGSize(width: minimum, height: 1),
                maxSize: CGSize(width: maximum, height: 0),
                isFixed: false
            ),
            for: tokens[index]
        )
        _ = try? frames()
    }

    func pack(_ index: Int, requested: CGFloat, observed: CGFloat) {
        var evidence = ObservedSizeEvidence()
        evidence.hints = ObservedPackingHints(width: ObservedAxisHint(requested: requested, observed: observed))
        _ = controller.workspaceManager.setObservedSizeEvidence(evidence, for: tokens[index])
        _ = try? frames()
    }

    func settle() {
        _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
        _ = controller.workspaceManager.animationDriver.tick(in: workspaceId, at: .infinity)
        controller.workspaceManager.withNiriViewportState(for: workspaceId) { $0.clearOffsetTransition() }
        _ = try? frames()
        _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
    }

    func frames() throws -> [CGRect] {
        let plans = controller.workspaceManager.withBatchedLayoutBuild {
            controller.niriLayoutHandler.layoutWithNiriEngine(activeWorkspaces: [workspaceId])
        }
        let plan = try XCTUnwrap(plans.first { $0.workspaceId == workspaceId })
        return try columns.compactMap { $0.windowNodes.first?.token }.map { token in
            if let frame = plan.diff.frameChanges.first(where: { $0.token == token })?.frame {
                return frame
            }
            return try XCTUnwrap(engine.findNode(for: token, in: workspaceId)?.renderedFrame)
        }
    }
}
