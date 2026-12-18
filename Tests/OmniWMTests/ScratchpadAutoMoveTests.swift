// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import CoreGraphics
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class ScratchpadAutoMoveTests: XCTestCase {
    private let area = CGRect(x: 8, y: 66, width: 3824, height: 1254)

    private let step = ScratchpadPlacement.cascadeStep

    func testASingleWindowLandsWhereCenterFloatingWindowPutsIt() {
        let size = CGSize(width: 900, height: 620)
        let current = CGRect(origin: CGPoint(x: area.minX + 40, y: area.minY + 30), size: size)
        let placed = ScratchpadPlacement.frames(
            sizes: [size], current: [current], in: area, horizontal: .middle, vertical: .middle
        )
        let centered = WMController.floatingFrame(.center, size: size, in: area)
        XCTAssertEqual(placed[0].size, size)
        XCTAssertEqual(placed[0].midX, centered.midX, accuracy: 1)
        XCTAssertEqual(placed[0].midY, centered.midY, accuracy: 1)
    }

    func testACascadeStepsOneTitleBarDownAndRightWithTheLastOneOnTop() {
        let sizes = [CGSize(width: 900, height: 600), CGSize(width: 400, height: 300), CGSize(width: 1200, height: 800)]
        let placed = ScratchpadPlacement.frames(
            sizes: sizes, current: sizes.map { CGRect(origin: .zero, size: $0) }, in: area,
            horizontal: .left, vertical: .top
        )
        XCTAssertEqual(placed.map(\.size), sizes)
        for index in placed.indices {
            XCTAssertEqual(placed[index].minX, area.minX + CGFloat(index) * step)
            XCTAssertEqual(placed[index].maxY, area.maxY - CGFloat(index) * step)
        }
    }

    func testRightMirrorsTheCascadeAndBottomKeepsItInside() {
        let sizes = [CGSize(width: 900, height: 600), CGSize(width: 400, height: 300), CGSize(width: 700, height: 500)]
        let placed = ScratchpadPlacement.frames(
            sizes: sizes, current: sizes.map { CGRect(origin: .zero, size: $0) }, in: area,
            horizontal: .right, vertical: .bottom
        )
        for index in placed.indices {
            XCTAssertEqual(placed[index].maxX, area.maxX - CGFloat(index) * step)
        }
        XCTAssertTrue(placed.allSatisfy { area.contains($0) }, "\(placed)")
        XCTAssertEqual(placed.map(\.minY).min(), area.minY)
        XCTAssertEqual(placed[0].maxY - placed[1].maxY, step)
    }

    func testWindowsTooBigShrinkToLeaveRoomForTheCascade() {
        let big = CGSize(width: area.width + 300, height: area.height + 300)
        let sizes = [big, big, big]
        let placed = ScratchpadPlacement.frames(
            sizes: sizes, current: sizes.map { CGRect(origin: .zero, size: $0) }, in: area,
            horizontal: .middle, vertical: .middle
        )
        let inset = CGFloat(sizes.count - 1) * step
        XCTAssertTrue(placed.allSatisfy { $0.size == CGSize(width: area.width - inset, height: area.height - inset) })
        XCTAssertTrue(placed.allSatisfy { area.contains($0) }, "\(placed)")
    }

    func testKeepLeavesThatAxisAsItIsAndCascadesTheOther() {
        let current = [
            CGRect(x: area.minX + 300, y: area.minY + 100, width: 500, height: 400),
            CGRect(x: area.minX + 700, y: area.minY + 200, width: 600, height: 300)
        ]
        let placed = ScratchpadPlacement.frames(
            sizes: current.map(\.size), current: current, in: area, horizontal: .keep, vertical: .top
        )
        XCTAssertEqual(placed.map(\.minX), current.map(\.minX))
        XCTAssertEqual(placed[0].maxY, area.maxY)
        XCTAssertEqual(placed[1].maxY, area.maxY - step)
    }

    func testAShareTakenInOneAreaScalesToAnother() {
        let small = CGRect(x: 0, y: 0, width: 1710, height: 1040)
        let size = CGSize(width: 855, height: 520)
        let share = ScratchpadPlacement.share(of: size, in: small)
        XCTAssertEqual(
            ScratchpadPlacement.fittedSize(share, in: area),
            CGSize(
                width: (area.width * size.width / small.width).rounded(),
                height: (area.height * size.height / small.height).rounded()
            )
        )
    }

    func testAutoMoveDefaultsOffAndRoundTripsThroughTheSettingsFile() throws {
        let settings = makeSettingsStore()
        XCTAssertFalse(settings.scratchpadAutoMove)
        XCTAssertEqual(settings.scratchpadAutoMove(for: 2), Move(slot: 2))
        settings.scratchpadAutoMove = true
        let custom = Move(slot: 2, horizontal: .left, vertical: .top, outerGaps: false, autoFit: false)
        settings.setScratchpadAutoMove(custom)
        settings.setScratchpadAutoMove(Move(slot: 3))

        let data = try SettingsLuauDocument.initialSource(settings.toExport())
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("autoMove = true"))

        settings.scratchpadAutoMove = false
        settings.setScratchpadAutoMove(Move(slot: 2))
        settings.applyExport(try SettingsLuauDocument(data).export)
        XCTAssertTrue(settings.scratchpadAutoMove)
        XCTAssertEqual(settings.scratchpadAutoMove(for: 2), custom)
        XCTAssertEqual(settings.scratchpadAutoMoveSlots, [custom])

        let canonical = String(decoding: try SettingsLuauDocument.initialSource(.defaults()), as: UTF8.self)
        var lines = canonical.components(separatedBy: "\n")
        let block = try XCTUnwrap(lines.firstIndex { $0.trimmingCharacters(in: .whitespaces) == "scratchpads = {" })
        let line = try XCTUnwrap(
            lines[block...].firstIndex { $0.trimmingCharacters(in: .whitespaces).hasPrefix("autoMove = ") }
        )
        lines.remove(at: line)
        XCTAssertFalse(try SettingsLuauDocument(Data(lines.joined(separator: "\n").utf8)).export.scratchpads.autoMove)
    }

    func testRevealingASlotPlacesItsWindowsOnlyWhenOnForThatSlot() throws {
        let cases: [(master: Bool, move: Move)] = [
            (false, Move(slot: 1)),
            (true, Move(slot: 1, horizontal: .keep, vertical: .keep, autoFit: false)),
            (true, Move(slot: 1, horizontal: .keep, vertical: .bottom)),
            (true, Move(slot: 1)),
            (true, Move(slot: 1, horizontal: .left, vertical: .top, outerGaps: false))
        ]
        for (master, move) in cases {
            let fixture = try makeFixture()
            fixture.controller.settings.scratchpadAutoMove = master
            fixture.controller.settings.setScratchpadAutoMove(move)
            let workingFrame = try XCTUnwrap(fixture.controller.area(for: fixture.workspace)?.workingFrame)
            let first = CGRect(x: workingFrame.minX + 40, y: workingFrame.minY + 30, width: 400, height: 300)
            let second = CGRect(x: first.minX + 150, y: first.minY + 80, width: 420, height: 320)
            let frames = [73_201: first, 73_202: second]
            let members = [73_201, 73_202].map { addMember(id: $0, frame: frames[$0]!, to: fixture) }
            let entries = members.compactMap { fixture.manager.entry(for: $0) }

            _ = fixture.controller.revealScratchpadMembers(
                entries, in: 1, on: fixture.workspace, monitor: fixture.monitor
            )

            let ordered = fixture.manager.scratchpadStackingOrder(members, preferring: nil)
            let current = ordered.map { frames[$0.windowId]! }
            let want = master && move.acts
                ? ScratchpadPlacement.frames(
                    sizes: current.map(\.size),
                    current: current,
                    in: fixture.controller.scratchpadMoveArea(
                        for: fixture.workspace, on: fixture.monitor, outerGaps: move.outerGaps
                    ),
                    horizontal: move.horizontal,
                    vertical: move.vertical
                )
                : current
            XCTAssertEqual(ordered.map { fixture.manager.floatingState(for: $0)?.lastFrame }, want, "\(move)")
        }
    }

    func testHidingRemembersTheShareAndTheNextShowScalesItToTheNewArea() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.scratchpadAutoMove = true
        let before = fixture.controller.scratchpadMoveArea(for: fixture.workspace, on: fixture.monitor, outerGaps: true)
        let frame = CGRect(x: before.minX + 50, y: before.minY + 40, width: 600, height: 400)
        let token = addMember(id: 73_301, frame: frame, to: fixture)
        let entry = try XCTUnwrap(fixture.manager.entry(for: token))

        fixture.controller.noteScratchpadFitShare(for: entry, monitor: fixture.monitor)
        let share = ScratchpadPlacement.share(of: frame.size, in: before)
        XCTAssertEqual(fixture.controller.scratchpadFit.shares[token], share)

        fixture.controller.settings.gaps.outerGapLeft += 300
        let after = fixture.controller.scratchpadMoveArea(for: fixture.workspace, on: fixture.monitor, outerGaps: true)
        XCTAssertNotEqual(after.width, before.width)
        _ = fixture.controller.revealScratchpadMembers([entry], in: 1, on: fixture.workspace, monitor: fixture.monitor)

        XCTAssertEqual(
            fixture.manager.floatingState(for: token)?.lastFrame.size,
            ScratchpadPlacement.fittedSize(share, in: after)
        )
    }

    func testAFrameOutsideTheAreaLeavesTheRememberedShareAlone() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.scratchpadAutoMove = true
        let area = fixture.controller.scratchpadMoveArea(for: fixture.workspace, on: fixture.monitor, outerGaps: true)
        let fitting = CGRect(x: area.minX + 20, y: area.minY + 20, width: 500, height: 300)
        let token = addMember(id: 73_401, frame: fitting, to: fixture)
        let entry = try XCTUnwrap(fixture.manager.entry(for: token))
        fixture.controller.noteScratchpadFitShare(for: entry, monitor: fixture.monitor)
        let share = ScratchpadPlacement.share(of: fitting.size, in: area)

        let oversized = CGRect(x: area.minX, y: area.minY, width: area.width + 600, height: 300)
        fixture.manager.updateFloatingGeometry(frame: oversized, for: token, referenceMonitor: fixture.monitor)
        fixture.controller.noteScratchpadFitShare(for: entry, monitor: fixture.monitor)

        XCTAssertEqual(fixture.controller.scratchpadFit.shares[token], share)
    }

    func testAShownSlotIsPlacedAgainAfterADisplayChange() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.scratchpadAutoMove = true
        let area = fixture.controller.scratchpadMoveArea(for: fixture.workspace, on: fixture.monitor, outerGaps: true)
        let oversized = CGRect(x: area.minX, y: area.minY, width: area.width + 600, height: 300)
        let token = addMember(id: 73_402, frame: oversized, to: fixture)

        fixture.controller.placeShownScratchpadsAfterDisplayChange()

        let frame = try XCTUnwrap(fixture.manager.floatingState(for: token)?.lastFrame)
        XCTAssertTrue(area.insetBy(dx: -1, dy: -1).contains(frame), "\(frame) in \(area)")
    }

    func testTheAreaWithoutOuterGapsContainsTheAreaWithThem() throws {
        let fixture = try makeFixture()
        fixture.controller.settings.gaps.outerGapLeft = 40
        let withGaps = fixture.controller.scratchpadMoveArea(
            for: fixture.workspace,
            on: fixture.monitor,
            outerGaps: true
        )
        let without = fixture.controller.scratchpadMoveArea(
            for: fixture.workspace,
            on: fixture.monitor,
            outerGaps: false
        )
        XCTAssertTrue(without.contains(withGaps))
        XCTAssertLessThan(without.minX, withGaps.minX)
    }

    private typealias Move = SettingsExport.ScratchpadAutoMove

    @MainActor
    private struct Fixture {
        let controller: WMController
        let workspace: WorkspaceDescriptor.ID
        let monitor: Monitor

        var manager: WorkspaceManager {
            controller.workspaceManager
        }
    }

    private func makeFixture() throws -> Fixture {
        let controller = InputControllerTestSupport.controller(for: self)
        controller.layoutRefreshController.suspendForLockScreen()
        let manager = controller.workspaceManager
        let monitor = try XCTUnwrap(manager.monitors.first)
        let workspace = try XCTUnwrap(controller.activeWorkspace()).id
        _ = manager.setActiveWorkspace(workspace, on: monitor.id)
        return Fixture(controller: controller, workspace: workspace, monitor: monitor)
    }

    private func addMember(id: Int, frame: CGRect, to fixture: Fixture) -> WindowToken {
        let pid = pid_t(906_000 + id)
        let token = fixture.manager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: id),
            pid: pid,
            windowId: id,
            to: fixture.workspace,
            mode: .floating
        )
        fixture.manager.updateFloatingGeometry(frame: frame, for: token, referenceMonitor: fixture.monitor)
        XCTAssertTrue(fixture.manager.setScratchpadMembership(token, to: 1))
        return token
    }

    private func makeSettingsStore() -> SettingsStore {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMScratchpadAutoMoveTests-\(UUID().uuidString)", isDirectory: true)
        return SettingsStore(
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
    }
}
