// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriVisibleContainerCountSettingsTests: XCTestCase {
    private struct Fixture {
        let controller: WMController
        let engine: NiriLayoutEngine
        let leftMonitor: Monitor
        let rightMonitor: Monitor
        let leftWorkspaceId: WorkspaceDescriptor.ID
        let rightWorkspaceId: WorkspaceDescriptor.ID
    }

    func testAutoSpanPerMonitorChangeOnlyRebalancesThatMonitor() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.niri.defaultContainerPrimarySpan = nil
        fixture.controller.updateNiriConfig(defaultContainerPrimarySpan: .some(nil))
        let before = widths(fixture)

        XCTAssertEqual(fixture.controller.settings.niri.visibleContainerCount, 2)
        overrideVisibleContainerCount(4, on: fixture.leftMonitor, fixture: fixture)
        fixture.controller.rebalanceNiriSizesForVisibleContainerCountChange(on: fixture.leftMonitor.id)

        let after = widths(fixture)
        XCTAssertEqual(after.left, [0.25, 0.25])
        XCTAssertEqual(after.right, before.right)
    }

    func testTheSetVisibleContainersCommandSetsTheWorkspaceInViewNotTheGlobalCount() throws {
        let fixture = try makeFixture { $0.defaultContainerPrimarySpan = nil }
        let globalCount = fixture.controller.settings.niri.visibleContainerCount
        let count = globalCount + 2
        try showLeftWorkspace(fixture)

        XCTAssertEqual(
            fixture.controller.commandHandler.performCommand(.sizing(.setVisibleContainers(count))),
            .executed
        )

        XCTAssertEqual(fixture.controller.settings.niri.visibleContainerCount, globalCount)
        XCTAssertFalse(fixture.controller.settings.niri.fitToVisibleContainerCount)
        XCTAssertEqual(fixture.engine.effectiveSettings(in: fixture.leftWorkspaceId).visibleContainerCount, count)
        XCTAssertEqual(fixture.engine.effectiveSettings(for: fixture.leftMonitor.id).visibleContainerCount, globalCount)
        XCTAssertEqual(
            fixture.engine.effectiveSettings(in: fixture.rightWorkspaceId).visibleContainerCount,
            globalCount
        )
        var expected = fixture.engine.effectiveSettings(for: fixture.leftMonitor.id)
        expected = expected.with(visibleContainerCount: count)
        XCTAssertEqual(fixture.engine.effectiveSettings(in: fixture.leftWorkspaceId), expected)
    }

    func testTheSetVisibleContainersCommandKeepsWidthsWhenTheCountIsAlreadyInUse() throws {
        let count = 3
        let fixture = try makeFixture { niri in
            niri.defaultContainerPrimarySpan = nil
            niri.visibleContainerCount = count
            niri.fitToVisibleContainerCount = true
        }
        try showLeftWorkspace(fixture)
        fixture.controller.workspaceManager.withEngineMutationScope(in: fixture.leftWorkspaceId) {
            fixture.engine.columns(in: fixture.leftWorkspaceId)[0].width = .proportion(0.4)
        }
        let before = widths(fixture)

        XCTAssertEqual(
            fixture.controller.commandHandler.performCommand(.sizing(.setVisibleContainers(count))),
            .executed
        )
        XCTAssertEqual(
            fixture.controller.commandHandler.performCommand(.sizing(.setVisibleContainers(count))),
            .noChange
        )

        XCTAssertEqual(fixture.engine.effectiveSettings(in: fixture.leftWorkspaceId).visibleContainerCount, count)
        XCTAssertEqual(widths(fixture).left, before.left)
        XCTAssertEqual(widths(fixture).right, before.right)
    }

    func testTheWorkspaceCountBeatsADisplayOverride() throws {
        let fixture = try makeFixture { $0.defaultContainerPrimarySpan = nil }
        let globalCount = fixture.controller.settings.niri.visibleContainerCount
        let overrideCount = globalCount + 1
        let workspaceCount = overrideCount + 1
        overrideVisibleContainerCount(overrideCount, on: fixture.leftMonitor, fixture: fixture)
        try showLeftWorkspace(fixture)

        XCTAssertEqual(
            fixture.controller.commandHandler.performCommand(.sizing(.setVisibleContainers(workspaceCount))),
            .executed
        )

        XCTAssertEqual(
            fixture.engine.effectiveSettings(in: fixture.leftWorkspaceId).visibleContainerCount,
            workspaceCount
        )
        XCTAssertEqual(
            fixture.engine.effectiveSettings(for: fixture.leftMonitor.id).visibleContainerCount,
            overrideCount
        )
        XCTAssertEqual(
            fixture.engine.effectiveSettings(in: fixture.rightWorkspaceId).visibleContainerCount,
            globalCount
        )
    }

    func testTheAutoSpanOfANewColumnFollowsTheWorkspaceCount() throws {
        let fixture = try makeFixture { $0.defaultContainerPrimarySpan = nil }
        let globalCount = fixture.controller.settings.niri.visibleContainerCount
        let workspaceCount = globalCount + 1
        try showLeftWorkspace(fixture)

        XCTAssertEqual(
            fixture.controller.commandHandler.performCommand(.sizing(.setVisibleContainers(workspaceCount))),
            .executed
        )

        XCTAssertEqual(
            fixture.engine.resolvedContainerResetPrimarySpan(in: fixture.leftWorkspaceId).proportion,
            1 / CGFloat(workspaceCount)
        )
        XCTAssertEqual(
            fixture.engine.resolvedContainerResetPrimarySpan(in: fixture.rightWorkspaceId).proportion,
            1 / CGFloat(globalCount)
        )
    }

    func testTheSetVisibleContainersCommandLeavesTheOtherDisplaysWorkspaceAlone() throws {
        let fixture = try makeFixture { $0.defaultContainerPrimarySpan = nil }
        let count = fixture.controller.settings.niri.visibleContainerCount + 2
        try showLeftWorkspace(fixture)
        let before = widths(fixture)

        XCTAssertEqual(
            fixture.controller.commandHandler.performCommand(.sizing(.setVisibleContainers(count))),
            .executed
        )

        XCTAssertNil(fixture.controller.settings.workspaces.configurations.first { $0.name == "2" }?.visibleContainers)
        XCTAssertEqual(widths(fixture).right, before.right)
    }

    private func showLeftWorkspace(_ fixture: Fixture) throws {
        XCTAssertTrue(
            fixture.controller.workspaceManager.setActiveWorkspace(fixture.leftWorkspaceId, on: fixture.leftMonitor.id)
        )
        XCTAssertEqual(fixture.controller.activeWorkspace()?.id, fixture.leftWorkspaceId)
    }

    private func makeBalanceFixture() throws -> Fixture {
        try makeFixture { niri in
            niri.defaultContainerPrimarySpan = nil
            niri.visibleContainerCount = 3
            niri.fitToVisibleContainerCount = true
            niri.shrinkToFit = true
        }
    }

    private func availableWidth(_ fixture: Fixture) -> CGFloat {
        let gap = fixture.controller.innerGap(for: fixture.leftMonitor)
        let count = CGFloat(fixture.engine.columns(in: fixture.leftWorkspaceId).count)
        return fixture.controller.shownWorkingFrame(on: fixture.leftMonitor).width - (count + 1) * gap
    }

    private func resizeFirstColumnByHand(to width: CGFloat, fixture: Fixture) {
        _ = drawnWidths(fixture)
        fixture.controller.workspaceManager.withEngineMutationScope(in: fixture.leftWorkspaceId) {
            let column = fixture.engine.columns(in: fixture.leftWorkspaceId)[0]
            fixture.engine.beginManualPrimarySpanResize(column, in: fixture.leftWorkspaceId, orientation: .horizontal)
            column.width = .fixed(width)
        }
    }

    private func drawnWidths(_ fixture: Fixture) -> [CGFloat] {
        let gap = fixture.controller.innerGap(for: fixture.leftMonitor)
        fixture.controller.workspaceManager.withEngineMutationScope(in: fixture.leftWorkspaceId) {
            _ = fixture.engine.calculateLayoutWithVisibility(
                state: fixture.controller.workspaceManager.niriViewportState(for: fixture.leftWorkspaceId),
                workspaceId: fixture.leftWorkspaceId,
                monitorFrame: fixture.controller.shownWorkingFrame(on: fixture.leftMonitor),
                gaps: (horizontal: gap, vertical: gap),
                orientation: .horizontal
            )
        }
        return fixture.engine.columns(in: fixture.leftWorkspaceId).map(\.cachedWidth)
    }

    func testMonitorAutoSpanRebalancesWhileGlobalSpanIsCustom() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.niri.defaultContainerPrimarySpan = 0.95
        fixture.controller.updateNiriConfig(defaultContainerPrimarySpan: 0.95)
        overrideSpan(.auto, on: fixture.leftMonitor, fixture: fixture)
        let before = widths(fixture)

        overrideVisibleContainerCount(4, on: fixture.leftMonitor, fixture: fixture)
        fixture.controller.rebalanceNiriSizesForVisibleContainerCountChange(on: fixture.leftMonitor.id)

        XCTAssertEqual(widths(fixture).left, [0.25, 0.25])
        XCTAssertEqual(widths(fixture).right, before.right)
        XCTAssertEqual(fixture.controller.settings.niri.defaultContainerPrimarySpan, 0.95)
    }

    func testResettingDisplayOverridesRestoresInheritedSpan() throws {
        let fixture = try makeFixture()
        overrideSpan(.custom(0.6), on: fixture.leftMonitor, fixture: fixture)
        let before = widths(fixture)

        fixture.controller.settings.niri.remove(for: fixture.leftMonitor)
        fixture.controller.updateMonitorNiriSettings()

        XCTAssertEqual(widths(fixture).left, [0.5, 0.5])
        XCTAssertEqual(widths(fixture).right, before.right)
    }

    private func overrideSpan(
        _ span: NiriContainerPrimarySpanOverride?,
        on monitor: Monitor,
        fixture: Fixture
    ) {
        var monitorSettings = fixture.controller.settings.niri.settings(for: monitor)
            ?? MonitorNiriSettings(monitorName: monitor.name)
        monitorSettings.defaultContainerPrimarySpan = span
        fixture.controller.settings.niri.update(monitorSettings, for: monitor)
        fixture.controller.updateMonitorNiriSettings()
    }

    private func overrideVisibleContainerCount(_ count: Int, on monitor: Monitor, fixture: Fixture) {
        var monitorSettings = fixture.controller.settings.niri.settings(for: monitor)
            ?? MonitorNiriSettings(monitorName: monitor.name)
        monitorSettings.visibleContainerCount = count
        fixture.controller.settings.niri.update(monitorSettings, for: monitor)
        fixture.controller.updateMonitorNiriSettings()
    }

    private func widths(_ fixture: Fixture) -> (left: [CGFloat], right: [CGFloat]) {
        func proportions(_ workspaceId: WorkspaceDescriptor.ID) -> [CGFloat] {
            fixture.engine.columns(in: workspaceId).map { column in
                if case let .proportion(value) = column.width { return value }
                return -1
            }
        }
        return (proportions(fixture.leftWorkspaceId), proportions(fixture.rightWorkspaceId))
    }

    private func makeFixture(configure: (NiriSettings) -> Void = { _ in }) throws -> Fixture {
        let leftMonitor = makeMonitor(displayId: 868_001, x: 0)
        let rightMonitor = makeMonitor(displayId: 868_002, x: 1600)
        let settings = makeSettings(left: leftMonitor, right: rightMonitor)
        configure(settings.niri)
        let controller = WMController(settings: settings)
        controller.workspaceManager.applyMonitorConfigurationChange([leftMonitor, rightMonitor])
        controller.workspaceManager.applySettings()
        let engine = NiriLayoutEngine()
        engine.animationClock = controller.animationClock
        controller.niriEngine = engine
        controller.niriLayoutHandler.syncMonitorsToNiriEngine()

        let leftWorkspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "1"))
        let rightWorkspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "2"))
        let workspaceIds = [leftWorkspaceId, leftWorkspaceId, rightWorkspaceId, rightWorkspaceId]
        for (index, workspaceId) in workspaceIds.enumerated() {
            controller.workspaceManager.withEngineMutationScope(in: workspaceId) {
                _ = engine.addWindow(
                    token: WindowToken(pid: 868, windowId: index + 1),
                    to: workspaceId,
                    afterSelection: nil
                )
            }
        }
        return Fixture(
            controller: controller,
            engine: engine,
            leftMonitor: leftMonitor,
            rightMonitor: rightMonitor,
            leftWorkspaceId: leftWorkspaceId,
            rightWorkspaceId: rightWorkspaceId
        )
    }

    private func makeSettings(left: Monitor, right: Monitor) -> SettingsStore {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("NiriVisibleContainerCountSettingsTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.animationsEnabled = false
        settings.niri.visibleContainerCount = 2
        settings.niri.fitToVisibleContainerCount = false
        settings.workspaces.defaultLayoutType = .niri
        settings.workspaces.configurations = [
            WorkspaceConfiguration(
                name: "1",
                monitorAssignment: .specificDisplay(OutputId(from: left)),
                layoutType: .niri
            ),
            WorkspaceConfiguration(
                name: "2",
                monitorAssignment: .specificDisplay(OutputId(from: right)),
                layoutType: .niri
            )
        ]
        return settings
    }

    private func makeMonitor(displayId: CGDirectDisplayID, x: CGFloat) -> Monitor {
        let frame = CGRect(x: x, y: 0, width: 1600, height: 900)
        return Monitor(
            id: .init(displayId: displayId),
            displayId: displayId,
            frame: frame,
            visibleFrame: frame,
            hasNotch: false,
            name: "Visible Containers \(displayId)"
        )
    }
}
