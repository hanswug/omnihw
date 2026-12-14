// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class WorkspaceVisibleContainersTests: XCTestCase {
    @MainActor private struct Fixture {
        let controller: WMController
        let main: Monitor
        let side: Monitor
        let ws1: WorkspaceDescriptor.ID
        let ws2: WorkspaceDescriptor.ID
        let ws3: WorkspaceDescriptor.ID
        let fileURL: URL

        var settings: SettingsStore {
            controller.settings
        }

        func engineCount(_ workspaceId: WorkspaceDescriptor.ID) throws -> Int {
            let engine = try XCTUnwrap(controller.niriEngine)
            XCTAssertEqual(
                engine.pageVisibleCount(in: workspaceId),
                engine.effectiveVisibleContainerCount(in: workspaceId)
            )
            return engine.effectiveVisibleContainerCount(in: workspaceId)
        }

        func row(_ name: String) throws -> WorkspaceConfiguration {
            try XCTUnwrap(settings.workspaces.configurations.first { $0.name == name })
        }
    }

    private let globalCount = 2
    private let sideCount = 4

    func testTheWorkspaceCountComesBeforeTheDisplayAndTheGlobalCount() throws {
        let fixture = try makeFixture()
        defer { cleanup(fixture) }
        let own = globalCount + 1
        setRow("1", entries: [WorkspaceVisibleContainerCount(monitor: fixture.main, count: own)], fixture)

        XCTAssertEqual(try fixture.engineCount(fixture.ws1), own)
        XCTAssertEqual(try fixture.engineCount(fixture.ws2), globalCount)
        XCTAssertEqual(try fixture.engineCount(fixture.ws3), sideCount)
        let row = try fixture.row("1")
        XCTAssertEqual(WorkspaceVisibleContainers.ownCount(in: row.visibleContainers, on: fixture.main), own)
        XCTAssertNil(WorkspaceVisibleContainers.ownCount(in: row.visibleContainers, on: fixture.side))
        XCTAssertEqual(fixture.controller.visibleContainerCount(shownOn: fixture.main), own)
        XCTAssertEqual(fixture.controller.visibleContainerCount(shownOn: fixture.side), sideCount)
    }

    func testALayoutPassRestoresACountTheEngineLost() throws {
        let fixture = try makeFixture()
        defer { cleanup(fixture) }
        let own = globalCount + 1
        setRow("1", entries: [WorkspaceVisibleContainerCount(monitor: fixture.main, count: own)], fixture)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        fixture.controller.workspaceManager.withEngineMutationScope {
            engine.updateWorkspaceVisibleContainerCounts([:], for: fixture.main.id)
        }
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), globalCount)

        fixture.controller.workspaceManager.withBatchedLayoutBuild {
            fixture.controller.niriLayoutHandler.layoutWithNiriEngine(activeWorkspaces: [fixture.ws1])
        }

        XCTAssertEqual(try fixture.engineCount(fixture.ws1), own)
    }

    func testAStoredCountIsClampedToTheCommandRange() throws {
        let fixture = try makeFixture()
        defer { cleanup(fixture) }
        let counts = WorkspaceVisibleContainers.counts
        setRow(
            "1",
            entries: [WorkspaceVisibleContainerCount(monitor: fixture.main, count: counts.upperBound + 1)],
            fixture
        )
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), counts.upperBound)

        setRow(
            "1",
            entries: [WorkspaceVisibleContainerCount(monitor: fixture.main, count: counts.lowerBound - 1)],
            fixture
        )
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), PagesLock.visibleContainerCount(counts.lowerBound))
    }

    func testTheCommandSetsOnlyTheWorkspaceInViewOnItsDisplay() throws {
        let fixture = try makeFixture()
        defer { cleanup(fixture) }
        let handler = fixture.controller.commandHandler
        let count = globalCount + 1

        XCTAssertEqual(handler.performCommand(.sizing(.setVisibleContainers(count))), .executed)

        XCTAssertEqual(fixture.settings.niri.visibleContainerCount, globalCount)
        let entries = try XCTUnwrap(try fixture.row("1").visibleContainers)
        XCTAssertEqual(entries.map(\.count), [count])
        XCTAssertNotNil(MonitorSettingsStore.get(for: fixture.main, in: entries))
        XCTAssertNil(MonitorSettingsStore.get(for: fixture.side, in: entries))
        XCTAssertNil(try fixture.row("2").visibleContainers)
        XCTAssertNil(try fixture.row("3").visibleContainers)
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), count)
        XCTAssertEqual(try fixture.engineCount(fixture.ws2), globalCount)
        XCTAssertEqual(try fixture.engineCount(fixture.ws3), sideCount)

        XCTAssertEqual(handler.performCommand(.sizing(.setVisibleContainers(count))), .noChange)
        XCTAssertEqual(handler.performCommand(.sizing(.setVisibleContainers(0))), .noChange)
        XCTAssertEqual(try fixture.row("1").visibleContainers, entries)
    }

    func testTheCommandReplacesTheEntryForTheSameDisplay() throws {
        let fixture = try makeFixture()
        defer { cleanup(fixture) }
        let handler = fixture.controller.commandHandler
        let first = globalCount + 1
        let second = first + 1

        XCTAssertEqual(handler.setWorkspaceVisibleContainers(first), .executed)
        let id = try XCTUnwrap(try fixture.row("1").visibleContainers?.first?.id)
        XCTAssertEqual(handler.setWorkspaceVisibleContainers(second), .executed)

        let entries = try XCTUnwrap(try fixture.row("1").visibleContainers)
        XCTAssertEqual(entries.map(\.id), [id])
        XCTAssertEqual(entries.map(\.count), [second])
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), second)
    }

    func testTheCommandLeavesADwindleWorkspaceAlone() throws {
        let fixture = try makeFixture()
        defer { cleanup(fixture) }
        fixture.settings.workspaces.configurations = fixture.settings.workspaces.configurations.map {
            $0.name == "1" ? $0.with(layoutType: .dwindle) : $0
        }

        XCTAssertEqual(fixture.controller.commandHandler.setWorkspaceVisibleContainers(globalCount + 1), .noChange)

        XCTAssertNil(try fixture.row("1").visibleContainers)
    }

    func testCountsFollowTheDisplayAcrossUnplugAndReplug() throws {
        let fixture = try makeFixture()
        defer { cleanup(fixture) }
        let mainOwn = globalCount + 1
        let sideOwn = sideCount - 1
        setRow("1", entries: [
            WorkspaceVisibleContainerCount(monitor: fixture.main, count: mainOwn),
            WorkspaceVisibleContainerCount(monitor: fixture.side, count: sideOwn)
        ], fixture)
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), mainOwn)

        applyMonitors([fixture.side], fixture)
        XCTAssertEqual(fixture.controller.workspaceManager.monitorId(for: fixture.ws1), fixture.side.id)
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), sideOwn)
        XCTAssertEqual(try fixture.engineCount(fixture.ws2), sideCount)

        applyMonitors([fixture.main, fixture.side], fixture)
        XCTAssertEqual(fixture.controller.workspaceManager.monitorId(for: fixture.ws1), fixture.main.id)
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), mainOwn)
        XCTAssertEqual(try fixture.engineCount(fixture.ws2), globalCount)
    }

    func testAFormulaCountIsRefused() throws {
        let count = globalCount + 1
        let fixture = try makeFixture { rows in
            """
            local count = \(count)
            return { niri = { visibleContainerCount = \(self.globalCount) }, workspaces = {
                \(rows[0].dropLast(2)), visibleContainers = { { id = "\(UUID())", monitorName = "Main",
                    monitorDisplayId = 700100, count = count } } },
                \(rows[1]), \(rows[2]) } }
            """
        }
        defer { cleanup(fixture) }
        XCTAssertNil(fixture.settings.configNotice)
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), count)
        let before = try String(contentsOf: fixture.fileURL, encoding: .utf8)

        XCTAssertEqual(
            fixture.controller.commandHandler.setWorkspaceVisibleContainers(count + 1),
            .workspaceStateConflict
        )

        XCTAssertEqual(try fixture.row("1").visibleContainers?.map(\.count), [count])
        XCTAssertEqual(try fixture.engineCount(fixture.ws1), count)
        XCTAssertEqual(try String(contentsOf: fixture.fileURL, encoding: .utf8), before)
    }

    func testTheEntriesRoundTripThroughTheSettingsFile() throws {
        let fixture = try makeFixture()
        defer { cleanup(fixture) }
        let count = globalCount + 1
        XCTAssertEqual(fixture.controller.commandHandler.setWorkspaceVisibleContainers(count), .executed)

        let saved = try SettingsLuauDocument(Data(contentsOf: fixture.fileURL)).export
        XCTAssertEqual(saved.workspaceConfigurations, fixture.settings.workspaces.configurations)
        let row = try XCTUnwrap(saved.workspaceConfigurations.first { $0.name == "1" })
        XCTAssertEqual(row.visibleContainers?.map(\.count), [count])
        XCTAssertTrue(
            saved.workspaceConfigurations.filter { $0.name != "1" }
                .allSatisfy { $0.visibleContainers == nil }
        )
    }

    func testAnUnknownKeyInAnEntryIsRejected() throws {
        let source = """
        return { workspaces = { { id = "\(UUID())", name = "1", monitorAssignment = { type = "main" },
            visibleContainers = { { id = "\(UUID())", monitorName = "Main", count = 3, span = 1 } } } } }
        """
        XCTAssertThrowsError(try SettingsLuauDocument(Data(source.utf8)))
    }

    private func setRow(_ name: String, entries: [WorkspaceVisibleContainerCount], _ fixture: Fixture) {
        fixture.settings.workspaces.configurations = fixture.settings.workspaces.configurations.map {
            $0.name == name ? $0.with(visibleContainers: entries) : $0
        }
        fixture.controller.updateWorkspaceConfig()
    }

    private func applyMonitors(_ monitors: [Monitor], _ fixture: Fixture) {
        fixture.controller.workspaceManager.applyMonitorConfigurationChange(monitors)
        fixture.controller.niriLayoutHandler.syncMonitorsToNiriEngine()
    }

    private func cleanup(_ fixture: Fixture) {
        fixture.controller.layoutRefreshController.resetState()
        try? FileManager.default.removeItem(at: fixture.fileURL.deletingLastPathComponent())
    }

    private func makeFixture(source: (([String]) -> String)? = nil) throws -> Fixture {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let main = monitor(700_100, "Main", x: 0)
        let side = monitor(700_101, "Side", x: 1600)
        let rows = [("1", main), ("2", main), ("3", side)].map { name, monitor in
            """
            { id = "\(UUID())", name = "\(name)", layoutType = "niri", monitorAssignment = { type = "specificDisplay",
                output = { displayId = \(monitor.displayId), name = "\(monitor.name)" } } }
            """
        }
        let persistence = SettingsFilePersistence(directory: root, startWatching: false, deferSaves: false)
        let text = source?(rows) ?? """
        return { niri = { visibleContainerCount = \(globalCount) }, workspaces = { \(rows.joined(separator: ", ")) } }
        """
        try Data(text.utf8).write(to: persistence.fileURL)
        let settings = SettingsStore(
            persistence: persistence, runtimeState: RuntimeStateStore(directory: root, deferSaves: false)
        )
        settings.animationsEnabled = false
        settings.niri.update(
            MonitorNiriSettings(
                monitorName: side.name,
                monitorDisplayId: side.displayId,
                visibleContainerCount: sideCount
            ),
            for: side
        )
        let controller = WMController(settings: settings)
        controller.workspaceManager.applyMonitorConfigurationChange([main, side])
        controller.workspaceManager.applySettings()
        let engine = NiriLayoutEngine()
        engine.animationClock = controller.animationClock
        controller.niriEngine = engine
        controller.niriLayoutHandler.syncMonitorsToNiriEngine()
        let manager = controller.workspaceManager
        let ws1 = try XCTUnwrap(manager.workspaceId(named: "1"))
        let ws3 = try XCTUnwrap(manager.workspaceId(named: "3"))
        XCTAssertTrue(manager.setActiveWorkspace(ws3, on: side.id, updateInteractionMonitor: false))
        XCTAssertTrue(manager.setActiveWorkspace(ws1, on: main.id))
        controller.layoutRefreshController.resetState()
        return try Fixture(
            controller: controller, main: main, side: side,
            ws1: ws1, ws2: XCTUnwrap(manager.workspaceId(named: "2")), ws3: ws3,
            fileURL: persistence.fileURL
        )
    }

    private func monitor(_ displayId: CGDirectDisplayID, _ name: String, x: CGFloat) -> Monitor {
        let frame = CGRect(x: x, y: 0, width: 1600, height: 900)
        return Monitor(
            id: .init(displayId: displayId), displayId: displayId,
            frame: frame, visibleFrame: frame, hasNotch: false, name: name
        )
    }
}
