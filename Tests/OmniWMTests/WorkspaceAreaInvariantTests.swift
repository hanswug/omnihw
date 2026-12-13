// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class WorkspaceAreaInvariantTests: XCTestCase {
    private let geometry = AreaGeometry()
    private var monitorFrame: CGRect {
        geometry.monitorFrame
    }

    private var padding: CGFloat {
        geometry.padding
    }

    private var presetPadding: CGFloat {
        geometry.presetPadding
    }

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
        let fixture = try makeFixture(AreaFixtureOptions(roomyLayout: .dwindle))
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
        XCTAssertEqual(slot.key.source, fixture.controller.areaSource(for: workspaceId, on: fixture.monitor))
        XCTAssertEqual(slot.value.workingFrame, fixture.controller.area(for: workspaceId).map(\.workingFrame))
    }

    private func makeFixture(_ options: AreaFixtureOptions = AreaFixtureOptions()) throws -> Fixture {
        try makeAreaFixture(geometry, options: options, testCase: self)
    }
}

@MainActor
final class WorkspacePaddingPresetTests: XCTestCase {
    private let geometry = AreaGeometry()

    func testAPresetOnForTheDisplayGivesItsOuterGaps() throws {
        let fixture = try makeFixture()
        let area = try XCTUnwrap(fixture.controller.area(for: try fixture.workspace("1")))
        XCTAssertEqual(area.workingFrame, geometry.presetWorkingFrame)
    }

    func testAPresetOffOnTheDisplayOrAnUnknownNameGivesTheDisplayGaps() throws {
        let otherDisplay = try makeFixture(AreaFixtureOptions(presetDisplayId: geometry.displayId + 1))
        XCTAssertEqual(
            otherDisplay.controller.areaSource(for: try otherDisplay.workspace("1"), on: otherDisplay.monitor),
            .display
        )
        let unknown = try makeFixture(AreaFixtureOptions(roomyPadding: "Missing"))
        XCTAssertEqual(unknown.controller.areaSource(for: try unknown.workspace("1"), on: unknown.monitor), .display)
        let plain = try XCTUnwrap(unknown.controller.area(for: try unknown.workspace("1")))
        XCTAssertEqual(plain.workingFrame, geometry.displayWorkingFrame)
    }

    func testTheBarNamesAPresetOnlyWhereItIsOn() throws {
        let fixture = try makeAreaFixture(geometry, options: AreaFixtureOptions(), testCase: self)
        let workspace = try fixture.workspace("1")
        XCTAssertEqual(fixture.controller.paddingName(for: workspace, on: fixture.monitor), "Roomy")
        XCTAssertNil(fixture.controller.paddingName(for: try fixture.workspace("2"), on: fixture.monitor))

        var options = AreaFixtureOptions()
        options.presetDisplayId = geometry.displayId + 1
        let elsewhere = try makeAreaFixture(geometry, options: options, testCase: self)
        XCTAssertNil(elsewhere.controller.paddingName(for: try elsewhere.workspace("1"), on: elsewhere.monitor))
    }

    func testALoneWindowFillsThePresetAreaWhateverTheFullscreenSwitchSays() throws {
        let fixture = try makeFixture(AreaFixtureOptions(fullscreenUsesOuterGaps: false))
        try fixture.show("1")
        let lone = try fixture.addWindow(id: 951, to: "1")
        XCTAssertEqual(try fixture.frame(of: lone, in: "1"), geometry.presetWorkingFrame)
        try fixture.show("2")
        let plain = try fixture.addWindow(id: 952, to: "2")
        XCTAssertEqual(try fixture.frame(of: plain, in: "2"), geometry.monitorFrame)
    }

    func testChangingAWorkspacePaddingChangesItsArea() throws {
        let fixture = try makeFixture(AreaFixtureOptions(roomyPadding: nil))
        let workspaceId = try fixture.workspace("1")
        XCTAssertEqual(fixture.controller.area(for: workspaceId)?.workingFrame, geometry.displayWorkingFrame)
        let settings = fixture.controller.settings.workspaces
        settings.configurations = settings.configurations.map { $0.name == "1" ? $0.with(padding: "Roomy") : $0 }
        XCTAssertEqual(fixture.controller.area(for: workspaceId)?.workingFrame, geometry.presetWorkingFrame)
    }

    func testPresetsAndPaddingRoundTripThroughLuau() throws {
        var export = SettingsExport.defaults()
        export.workspacePaddingPresets = [WorkspacePaddingPreset(name: "Single", displays: [
            WorkspacePaddingDisplayValues(
                monitorName: "Ark", monitorDisplayUUID: "37D8832A-2D66-02CA-B9F7-8F30A301B231",
                left: 640, right: 640, top: 720
            )
        ])]
        export.workspaceConfigurations[0] = export.workspaceConfigurations[0].with(padding: "Single")
        let decoded = try SettingsLuauFixture.decode(SettingsLuauDocument.initialSource(export))
        XCTAssertEqual(decoded.workspacePaddingPresets, export.workspacePaddingPresets)
        XCTAssertEqual(decoded.workspaceConfigurations[0].padding, "Single")
        XCTAssertNil(decoded.workspaceConfigurations[1].padding)
    }

    private func makeFixture(_ options: AreaFixtureOptions = AreaFixtureOptions()) throws -> Fixture {
        try makeAreaFixture(geometry, options: options, testCase: self)
    }
}

@MainActor
final class WorkspacePaddingCommandTests: XCTestCase {
    private let geometry = AreaGeometry()

    func testCyclingStepsThroughThePresetsOnTheDisplayThenBackToNone() throws {
        let fixture = try makeAreaFixture(geometry, options: AreaFixtureOptions(roomyPadding: nil), testCase: self)
        let gaps = fixture.controller.settings.gaps
        let roomy = try XCTUnwrap(gaps.paddingPresets.first)
        var second = roomy
        second.name = "Second"
        var elsewhere = roomy
        elsewhere.name = "Elsewhere"
        elsewhere.displays = elsewhere.displays.map { row in
            var moved = row
            moved.monitorDisplayId = geometry.displayId + 1
            return moved
        }
        gaps.paddingPresets = [roomy, elsewhere, second]
        try fixture.show("1")
        let onDisplay = gaps.paddingPresets.filter { $0.values(for: fixture.monitor) != nil }.map(\.name)
        let expected: [String?] = onDisplay.map(Optional.some) + [nil, onDisplay.first]
        var seen: [String?] = []
        for _ in expected {
            XCTAssertEqual(fixture.controller.commandHandler.performCommand(.workspace(.cyclePadding)), .executed)
            seen.append(fixture.padding(of: "1"))
        }
        XCTAssertEqual(seen, expected)
        XCTAssertNil(fixture.padding(of: "2"))
        XCTAssertEqual(
            fixture.controller.area(for: try fixture.workspace("1"))?.workingFrame,
            geometry.presetWorkingFrame
        )
    }

    func testCyclingWithNoPresetOnTheDisplayChangesNothing() throws {
        let fixture = try makeAreaFixture(
            geometry,
            options: AreaFixtureOptions(presetDisplayId: geometry.displayId + 1, roomyPadding: nil),
            testCase: self
        )
        try fixture.show("1")
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(.workspace(.cyclePadding)), .noChange)
        XCTAssertNil(fixture.padding(of: "1"))
    }

    func testAPresetChangeAlsoLaysOutTheHiddenWorkspacesThatUseIt() throws {
        let fixture = try makeAreaFixture(geometry, options: AreaFixtureOptions(), testCase: self)
        try fixture.show("2")
        let controller = fixture.controller
        defer { controller.layoutRefreshController.resetState() }
        _ = controller.workspacesToLayOutAfterPaddingChange()
        XCTAssertEqual(controller.workspacesToLayOutAfterPaddingChange(), [])
        controller.layoutRefreshController.resetState()
        controller.settings.gaps.paddingPresets[0].displays[0].top += Double(geometry.presetTop)
        controller.updateMonitorGapSettings()
        XCTAssertEqual(affectedWorkspaces(controller), [try fixture.workspace("1"), try fixture.workspace("2")])
    }

    func testTakingAHiddenWorkspaceOffItsPresetInSettingsLaysItOut() throws {
        let fixture = try makeAreaFixture(geometry, options: AreaFixtureOptions(), testCase: self)
        try fixture.show("2")
        let controller = fixture.controller
        defer { controller.layoutRefreshController.resetState() }
        _ = controller.workspacesToLayOutAfterPaddingChange()
        controller.layoutRefreshController.resetState()
        controller.settings.workspaces.configurations = controller.settings.workspaces.configurations.map {
            $0.name == "1" ? $0.with(padding: nil) : $0
        }
        controller.updateWorkspaceConfig()
        XCTAssertEqual(affectedWorkspaces(controller), [try fixture.workspace("1"), try fixture.workspace("2")])
    }

    private func affectedWorkspaces(_ controller: WMController) -> Set<WorkspaceDescriptor.ID>? {
        let state = controller.layoutRefreshController.layoutState
        return (state.pendingRefresh ?? state.activeRefresh)?.affectedWorkspaceIds
    }

    func testTogglingTheLayoutKeepsThePadding() throws {
        let fixture = try makeAreaFixture(geometry, options: AreaFixtureOptions(), testCase: self)
        try fixture.show("1")
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(.workspace(.toggleLayout)), .executed)
        XCTAssertEqual(fixture.padding(of: "1"), "Roomy")
    }
}

private struct AreaGeometry {
    let monitorFrame = CGRect(x: 0, y: 0, width: 2400, height: 1200)
    let displayId: CGDirectDisplayID = 9_321
    let padding: CGFloat = 20
    let presetPadding: CGFloat = 200
    let presetTop: CGFloat = 300
    let gap: CGFloat = 10

    var displayWorkingFrame: CGRect {
        monitorFrame.insetBy(dx: padding, dy: padding)
    }

    var presetWorkingFrame: CGRect {
        CGRect(
            x: monitorFrame.minX + presetPadding,
            y: monitorFrame.minY,
            width: monitorFrame.width - 2 * presetPadding,
            height: monitorFrame.height - presetTop
        )
    }
}

private struct AreaFixtureOptions {
    var roomyLayout: LayoutType = .niri
    var fullscreenUsesOuterGaps = true
    var presetDisplayId: CGDirectDisplayID?
    var roomyPadding: String? = "Roomy"
}

@MainActor
private func makeAreaFixture(
    _ geometry: AreaGeometry,
    options: AreaFixtureOptions,
    testCase: XCTestCase
) throws -> Fixture {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("OmniWMWorkspaceAreaInvariantTests-\(UUID().uuidString)", isDirectory: true)
    testCase.addTeardownBlock { try? FileManager.default.removeItem(at: root) }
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
    settings.gaps.size = Double(geometry.gap)
    settings.gaps.outerGapLeft = Double(geometry.padding)
    settings.gaps.outerGapRight = Double(geometry.padding)
    settings.gaps.outerGapTop = Double(geometry.padding)
    settings.gaps.outerGapBottom = Double(geometry.padding)
    settings.niri.edgeGaps = false
    settings.gaps.fullscreenUsesOuterGaps = options.fullscreenUsesOuterGaps
    let monitor = Monitor(
        id: .init(displayId: geometry.displayId), displayId: geometry.displayId,
        frame: geometry.monitorFrame, visibleFrame: geometry.monitorFrame, hasNotch: false, name: "Area"
    )
    let output = OutputId(from: monitor)
    settings.gaps.paddingPresets = [WorkspacePaddingPreset(name: "Roomy", displays: [
        WorkspacePaddingDisplayValues(
            monitorName: monitor.name, monitorDisplayId: options.presetDisplayId ?? geometry.displayId,
            left: Double(geometry.presetPadding), right: Double(geometry.presetPadding),
            top: Double(geometry.presetTop), bottom: 0
        )
    ])]
    settings.workspaces.configurations = [
        WorkspaceConfiguration(
            name: "1", monitorAssignment: .specificDisplay(output), layoutType: options.roomyLayout,
            padding: options.roomyPadding
        ),
        WorkspaceConfiguration(name: "2", monitorAssignment: .specificDisplay(output), layoutType: .niri)
    ]
    let controller = WMController(settings: settings)
    controller.motionPolicy.animationsEnabled = false
    controller.setGapSize(geometry.gap, publishChange: false)
    controller.workspaceManager.applyMonitorConfigurationChange([monitor])
    controller.workspaceManager.applySettings()
    controller.niriLayoutHandler.enableNiriLayout()
    controller.syncMonitorsToNiriEngine()
    return Fixture(controller: controller, monitor: monitor)
}

@MainActor
private final class Fixture {
    let controller: WMController
    let monitor: Monitor

    init(controller: WMController, monitor: Monitor) {
        self.controller = controller
        self.monitor = monitor
    }

    func padding(of name: String) -> String? {
        controller.settings.workspaces.configurations.first { $0.name == name }?.padding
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
