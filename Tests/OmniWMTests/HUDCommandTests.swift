// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class HUDCommandTests: XCTestCase {
    @MainActor
    private struct Fixture {
        let controller: WMController
        let workspaceId: WorkspaceDescriptor.ID
        let tokens: [WindowToken]

        func perform(_ command: HotkeyCommand) {
            XCTAssertEqual(controller.commandHandler.performCommand(command), .executed, "\(command)")
        }
    }

    func testEachStateCommandShowsWhatItChanged() throws {
        let fixture = try makeFixture(windows: 2, visibleContainers: 2)
        let hud = fixture.controller.hud

        fixture.perform(.sizing(.setVisibleContainers(3)))
        XCTAssertEqual(hud.message, .visibleContainers(3))

        fixture.perform(.windowState(.toggleFloating))
        XCTAssertEqual(hud.message, .floating(true))
        fixture.perform(.windowState(.toggleFloating))
        XCTAssertEqual(hud.message, .floating(false))

        fixture.perform(.fullscreen(.managed))
        XCTAssertEqual(hud.message, .fullscreen(true))
        fixture.perform(.fullscreen(.managed))
        XCTAssertEqual(hud.message, .fullscreen(false))

        fixture.perform(.sizing(.toggleContainerFullPrimarySpan))
        XCTAssertEqual(hud.message, .fullContainer(true))

        fixture.perform(.workspace(.toggleLayout))
        XCTAssertEqual(hud.message, .layout(.dwindle))
    }

    func testASwitchByCommandNamesTheWorkspaceAndOneWithoutACommandShowsNothing() throws {
        let fixture = try makeFixture(windows: 1, visibleContainers: 2)
        let manager = fixture.controller.workspaceManager
        let second = try XCTUnwrap(manager.workspaceId(for: "2", createIfMissing: true))

        fixture.perform(.workspace(.switchTo(1)))
        XCTAssertEqual(fixture.controller.activeWorkspace()?.id, second)
        let onDisplay = manager.workspaces(on: try XCTUnwrap(manager.monitorId(for: second))).map(\.id)
        XCTAssertEqual(
            fixture.controller.hud.message,
            .workspace(name: "2", number: try XCTUnwrap(onDisplay.firstIndex(of: second)) + 1, count: onDisplay.count)
        )
        XCTAssertEqual(fixture.controller.hud.message?.text, "Workspace 2\n2 of \(onDisplay.count)")

        fixture.controller.hud.hide()
        _ = manager.focusWorkspace(named: "1")
        XCTAssertEqual(fixture.controller.activeWorkspace()?.id, fixture.workspaceId)
        XCTAssertNil(fixture.controller.hud.message)
    }

    func testMovingFocusOntoTheNextPageShowsThePage() throws {
        let fixture = try makeFixture(windows: 3, visibleContainers: 2)
        let pages = try XCTUnwrap(fixture.controller.hudPagePosition(in: fixture.workspaceId))
        XCTAssertEqual(pages, NiriPagePosition(number: 1, count: 2))

        fixture.perform(.focus(.right))
        XCTAssertNil(fixture.controller.hud.message)
        fixture.perform(.focus(.right))
        XCTAssertEqual(fixture.controller.hud.message, .page(number: 2, count: 2))
    }

    func testWithTheSwitchOffNothingShows() throws {
        let fixture = try makeFixture(windows: 2, visibleContainers: 2)
        fixture.controller.settings.hud = false

        fixture.perform(.sizing(.setVisibleContainers(3)))
        fixture.perform(.windowState(.toggleFloating))
        XCTAssertNil(fixture.controller.hud.message)
    }

    func testANewWindowJoiningAsATabSaysSo() throws {
        let fixture = try makeFixture(windows: 2, visibleContainers: 2)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let token = addWindow(840_451, to: fixture)
        fixture.controller.noteNewWindowForHUD(token)
        engine.noteInitialPlacement(
            NiriInitialPlacement(
                workspaceId: fixture.workspaceId,
                action: .init(otherwise: .default, atColumnCount: 2, atCountAction: .focusedTab),
                anchor: fixture.tokens[1]
            ),
            for: token
        )

        sync(fixture.tokens + [token], in: fixture)

        let column = try XCTUnwrap(engine.findNode(for: token, in: fixture.workspaceId)?.parent as? NiriContainer)
        XCTAssertEqual(column.children.count, 2)
        XCTAssertEqual(fixture.controller.hud.message, .newTab(app: fixture.controller.hudAppName(for: token)))
        XCTAssertTrue(fixture.controller.hud.pendingNewWindows.isEmpty)
    }

    func testANewWindowOnAnotherPageSaysWhichPage() throws {
        let fixture = try makeFixture(windows: 2, visibleContainers: 2)
        let token = addWindow(840_452, to: fixture)
        fixture.controller.noteNewWindowForHUD(token)

        sync(fixture.tokens + [token], in: fixture)

        let page = try XCTUnwrap(fixture.controller.hudPagePosition(in: fixture.workspaceId))
        XCTAssertEqual(page.count, 2)
        XCTAssertEqual(
            fixture.controller.hud.message,
            .newPage(app: fixture.controller.hudAppName(for: token), page: 2)
        )
    }

    func testAWindowThatWasNotJustOpenedStaysQuiet() throws {
        let fixture = try makeFixture(windows: 2, visibleContainers: 2)
        let token = addWindow(840_453, to: fixture)

        sync(fixture.tokens + [token], in: fixture)

        XCTAssertNil(fixture.controller.hud.message)
    }

    func testARefusedMinimumShowsOnlyWhenTheMinimumGrows() throws {
        let fixture = try makeFixture(windows: 1, visibleContainers: 2)
        let token = fixture.tokens[0]
        let app = fixture.controller.hudAppName(for: token)

        fixture.controller.showRefusedMinimumHUD(width: 640, previous: 640, for: token, in: fixture.workspaceId)
        XCTAssertNil(fixture.controller.hud.message)
        fixture.controller.showRefusedMinimumHUD(width: 640, previous: 0, for: token, in: fixture.workspaceId)
        XCTAssertEqual(fixture.controller.hud.message, .refusedMinimum(app: app, width: 640))
    }

    private func addWindow(_ windowId: Int, to fixture: Fixture) -> WindowToken {
        let pid = pid_t(windowId)
        return fixture.controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: windowId),
            pid: pid,
            windowId: windowId,
            to: fixture.workspaceId
        )
    }

    private func sync(_ tokens: [WindowToken], in fixture: Fixture) {
        let controller = fixture.controller
        guard let engine = controller.niriEngine else { return XCTFail("no Niri engine") }
        let arrivals = controller.hudArrivals(among: tokens, in: fixture.workspaceId, engine: engine)
        controller.workspaceManager.withEngineMutationScope {
            engine.syncWindowsWithInitialPlacement(
                tokens,
                target: NiriInsertionTarget(workspaceId: fixture.workspaceId, selectedNodeId: nil, focusedToken: nil),
                unpositionedPlacements: nil,
                allowsInitialPlacement: true
            ) { _ in nil }
        }
        controller.showArrivalHUD(arrivals, in: fixture.workspaceId, engine: engine)
    }

    private func makeFixture(windows: Int, visibleContainers: Int) throws -> Fixture {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMHUDCommandTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.niri.visibleContainerCount = visibleContainers
        settings.niri.shrinkToFit = true
        let controller = WMController(
            settings: settings,
            windowFocusOperations: WindowFocusOperations(
                activateApp: { _ in },
                focusSpecificWindow: { _, _, _ in },
                raiseWindow: { _ in }
            )
        )
        let frame = CGRect(x: 0, y: 0, width: 1600, height: 900)
        let monitor = Monitor(
            id: .init(displayId: 840_201), displayId: 840_201, frame: frame, visibleFrame: frame,
            hasNotch: false, name: "HUD Commands"
        )
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(for: "1", createIfMissing: true))
        _ = controller.workspaceManager.focusWorkspace(named: "1")
        controller.niriLayoutHandler.enableNiriLayout()
        controller.updateNiriConfig(visibleContainerCount: visibleContainers, shrinkToFit: true)
        controller.layoutRefreshController.resetState()
        let engine = try XCTUnwrap(controller.niriEngine)
        var tokens: [WindowToken] = []
        var previous: NiriWindow?
        for index in 0 ..< windows {
            let pid = pid_t(840_301 + index)
            let token = controller.workspaceManager.addWindow(
                AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: 840_401 + index),
                pid: pid,
                windowId: 840_401 + index,
                to: workspaceId
            )
            previous = engine.addWindow(token: token, to: workspaceId, afterSelection: previous?.id)
            tokens.append(token)
        }
        let first = try XCTUnwrap(engine.findNode(for: tokens[0], in: workspaceId))
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: first.id,
            focusedToken: first.token,
            in: workspaceId,
            onMonitor: controller.workspaceManager.monitorId(for: workspaceId)
        )
        _ = controller.workspaceManager.setManagedFocus(first.token, in: workspaceId)
        addTeardownBlock { controller.hud.destroy() }
        return Fixture(controller: controller, workspaceId: workspaceId, tokens: tokens)
    }
}
