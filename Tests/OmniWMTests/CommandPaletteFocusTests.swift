// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Carbon
import Combine
@testable import OmniWM
import OmniWMAutomation
import OmniWMIPC
import XCTest

@MainActor
final class CommandPaletteFocusTests: XCTestCase {
    func testAnimatedPaletteRevealsCompactAndExpandsWhileSearchStaysFocused() async throws {
        let fixture = CommandPaletteFocusFixture(animationsEnabled: true)
        defer { fixture.cleanup() }
        let panel = try await showAndWaitForEditing(fixture)
        let compactFrame = panel.frame

        XCTAssertTrue(fixture.palette.isVisible)
        XCTAssertTrue(panel.isVisible)
        XCTAssertFalse(fixture.palette.isExpanded)
        XCTAssertLessThan(compactFrame.height, 100)

        let revealed = expectation(description: "Compact palette completes its reveal")
        let revealObservation = panel.publisher(for: \.alphaValue, options: [.initial, .new])
            .first { $0 >= 0.99 }
            .sink { _ in revealed.fulfill() }
        await fulfillment(of: [revealed], timeout: failureBound)
        revealObservation.cancel()
        XCTAssertEqual(panel.frame.height, compactFrame.height)

        let expanded = expectation(description: "Animated panel reaches expanded height")
        let resizeEvents = NotificationCenter.default.publisher(for: NSWindow.didResizeNotification, object: panel)
            .compactMap { ($0.object as? NSPanel)?.frame.height }
            .share()
        let expandedObservation = resizeEvents
            .first { $0 >= CommandPalettePanel.expandedHeight - 0.5 }
            .sink { _ in expanded.fulfill() }

        try fixture.insertText("first")
        XCTAssertTrue(fixture.palette.isExpanded)
        XCTAssertEqual(panel.frame.height, compactFrame.height)
        await fulfillment(of: [expanded], timeout: failureBound)
        expandedObservation.cancel()
        fixture.layout()
        XCTAssertTrue(fixture.palette.isExpanded)
        XCTAssertEqual(panel.frame.height, CommandPalettePanel.expandedHeight)
        XCTAssertTrue(panel.firstResponder is NSTextView)
        try fixture.insertText(" second")
        XCTAssertEqual(fixture.palette.searchText, "first second")

        let closing = expectation(description: "Cancel animation starts collapsing the panel")
        let closingObservation = resizeEvents
            .first { $0 < CommandPalettePanel.expandedHeight - 0.5 }
            .sink { _ in closing.fulfill() }
        fixture.palette.toggle(wmController: fixture.controller)
        XCTAssertFalse(fixture.palette.isVisible)
        XCTAssertEqual(panel.frame.height, CommandPalettePanel.expandedHeight)
        XCTAssertEqual(fixture.palette.searchText, "first second")
        await fulfillment(of: [closing], timeout: failureBound)
        closingObservation.cancel()
        XCTAssertEqual(fixture.palette.searchText, "first second")

        let reopenedPanel = try await showAndWaitForEditing(fixture)
        XCTAssertTrue(reopenedPanel === panel)
        let reopenedExpansion = expectation(description: "Reopened palette reaches expanded height")
        let reopenedObservation = resizeEvents
            .first { $0 >= CommandPalettePanel.expandedHeight - 0.5 }
            .sink { _ in reopenedExpansion.fulfill() }
        try fixture.insertText("reopened")
        await fulfillment(of: [reopenedExpansion], timeout: failureBound)
        reopenedObservation.cancel()
        XCTAssertTrue(panel.isVisible)
        XCTAssertTrue(fixture.palette.isVisible)
        XCTAssertTrue(fixture.palette.isExpanded)
        XCTAssertEqual(fixture.palette.searchText, "reopened")
        XCTAssertTrue(panel.firstResponder is NSTextView)
    }

    func testTypingExpandsCompactPaletteAndKeepsSearchEditable() async throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let panel = try await showAndWaitForEditing(fixture)
        let compactFrame = panel.frame

        XCTAssertFalse(fixture.palette.isExpanded)
        XCTAssertLessThan(compactFrame.height, 100)

        try fixture.insertText("first")
        fixture.layout()

        XCTAssertTrue(fixture.palette.isExpanded)
        XCTAssertGreaterThan(panel.frame.height, compactFrame.height + 200)
        XCTAssertEqual(panel.frame.maxY, compactFrame.maxY)
        try fixture.insertText(" second")
        XCTAssertEqual(fixture.palette.searchText, "first second")
    }

    func testOpeningAndReopeningFocusSearchWithoutClicking() async throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let panel = try await showAndWaitForEditing(fixture)

        try fixture.insertText("first")
        XCTAssertEqual(fixture.palette.searchText, "first")

        fixture.palette.toggle(wmController: fixture.controller)
        fixture.layout()
        XCTAssertFalse(fixture.palette.isVisible)
        XCTAssertFalse(panel.isVisible)

        let reopenedPanel = try await showAndWaitForEditing(fixture)
        XCTAssertTrue(reopenedPanel === panel)
        XCTAssertEqual(fixture.palette.searchText, "")
        try fixture.insertText("second")
        XCTAssertEqual(fixture.palette.searchText, "second")
    }

    func testCommandSelectionRunsThroughDispatcherAndDismisses() throws {
        var dispatched: [HotkeyCommand] = []
        let fixture = CommandPaletteFocusFixture { environment in
            environment.performCommand = { _, command in
                dispatched.append(command)
                return .executed
            }
        }
        defer { fixture.cleanup() }
        _ = try fixture.show()

        fixture.palette.selectMode(.commands)
        fixture.palette.selectedItemID = .command("raiseAllFloatingWindows")
        fixture.palette.selectCurrent()

        XCTAssertEqual(dispatched, [.raiseAllFloatingWindows])
        XCTAssertFalse(fixture.palette.isVisible)
    }

    func testOpeningSettingsOrWelcomeRunsWithoutRestoringTheCapturedApp() throws {
        let app = NSRunningApplication.current
        var dispatched: [HotkeyCommand] = []
        var failures: [String] = []
        var restoreAttempts: [pid_t] = []
        let fixture = CommandPaletteFocusFixture { environment in
            environment.ownProcessIdentifier = { app.processIdentifier &+ 1 }
            environment.frontmostApplication = { app }
            environment.runningApplication = { $0 == app.processIdentifier ? app : nil }
            environment.restoreCommandFocus = {
                restoreAttempts.append($0.app.processIdentifier)
                return false
            }
            environment.presentCommandFailure = { failures.append($0) }
            environment.performCommand = { _, command in
                dispatched.append(command)
                return .executed
            }
        }
        defer { fixture.cleanup() }
        for (id, expected) in [
            ("raiseAllFloatingWindows", [HotkeyCommand]()), ("openSettings", [.openSettings])
        ] {
            dispatched.removeAll()
            failures.removeAll()
            restoreAttempts.removeAll()
            _ = try fixture.show()
            XCTAssertEqual(
                fixture.palette.focusSession.restoreFocusTarget?.app.processIdentifier,
                app.processIdentifier
            )
            fixture.palette.selectMode(.commands)
            fixture.palette.selectedItemID = .command(id)
            fixture.palette.selectCurrent()
            XCTAssertEqual(dispatched, expected, id)
            XCTAssertEqual(failures.isEmpty, !expected.isEmpty, id)
            XCTAssertEqual(restoreAttempts, expected.isEmpty ? [app.processIdentifier] : [], id)
        }
    }

    func testCommandForInactiveLayoutCannotBeSelected() throws {
        var dispatched: [HotkeyCommand] = []
        let fixture = CommandPaletteFocusFixture { environment in
            environment.performCommand = { _, command in
                dispatched.append(command)
                return .executed
            }
        }
        defer { fixture.cleanup() }
        _ = try fixture.show()
        let incompatible = try XCTUnwrap(fixture.palette.commandItems.first { !$0.isLayoutCompatible })

        fixture.palette.selectMode(.commands)
        fixture.palette.selectedItemID = .command(incompatible.id)
        fixture.palette.selectCurrent()

        XCTAssertTrue(dispatched.isEmpty)
        XCTAssertTrue(fixture.palette.isVisible)
    }

    func testSelectingPaletteToggleClosesWithoutReopening() throws {
        var dispatched: [HotkeyCommand] = []
        let fixture = CommandPaletteFocusFixture { environment in
            environment.performCommand = { _, command in
                dispatched.append(command)
                return .executed
            }
        }
        defer { fixture.cleanup() }
        _ = try fixture.show()

        fixture.palette.selectMode(.commands)
        fixture.palette.selectedItemID = .command("openCommandPalette")
        fixture.palette.selectCurrent()

        XCTAssertFalse(fixture.palette.isVisible)
        XCTAssertTrue(dispatched.isEmpty)
    }

    func testSelectingCurrentPaletteModeCommandKeepsQueryAndStaysOpen() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        _ = try fixture.show(mode: .commands)

        fixture.palette.searchText = "commands"
        fixture.palette.selectedItemID = .command("openCommandPalette.commands")
        fixture.palette.selectCurrent()

        XCTAssertTrue(fixture.palette.isVisible)
        XCTAssertEqual(fixture.palette.selectedMode, .commands)
        XCTAssertEqual(fixture.palette.searchText, "commands")
        XCTAssertEqual(fixture.palette.selectedItemID, .command("openCommandPalette.commands"))
    }

    func testCommandWaitsForCapturedAppAndWindowFocus() {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let app = NSRunningApplication.current
        var frontmostApp: NSRunningApplication?
        var focusedWindowID: CGWindowID = 43
        var dispatched: [HotkeyCommand] = []
        var environment = CommandPaletteEnvironment()
        environment.ownProcessIdentifier = { -1 }
        environment.runningApplication = { pid in pid == app.processIdentifier ? app : nil }
        environment.frontmostApplication = { frontmostApp }
        environment.restoreCommandFocus = { _ in true }
        environment.focusedWindowID = { _ in focusedWindowID }
        environment.performCommand = { _, command in
            dispatched.append(command)
            return .executed
        }
        let focusSession = CommandPaletteFocusSession(environment: environment)
        let executor = CommandPaletteActionExecutor(environment: environment, focusSession: focusSession)
        let target = CommandPaletteFocusTarget(app: .init(app: app), focusedWindow: nil, focusedWindowID: 42)

        executor.perform(.command(fixture.controller, .raiseAllFloatingWindows, target))
        XCTAssertTrue(dispatched.isEmpty)
        frontmostApp = app
        executor.applicationActivated(pid: app.processIdentifier)
        XCTAssertTrue(dispatched.isEmpty)
        focusedWindowID = 42
        executor.focusedWindowChanged(pid: app.processIdentifier)
        executor.focusedWindowChanged(pid: app.processIdentifier)
        XCTAssertEqual(dispatched, [.raiseAllFloatingWindows])
    }

    func testCancelledCommandHandoffDoesNotDispatch() {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let app = NSRunningApplication.current
        var frontmostApp: NSRunningApplication?
        var dispatched: [HotkeyCommand] = []
        var presentedMessages: [String] = []
        var environment = CommandPaletteEnvironment()
        environment.ownProcessIdentifier = { -1 }
        environment.runningApplication = { pid in pid == app.processIdentifier ? app : nil }
        environment.frontmostApplication = { frontmostApp }
        environment.restoreCommandFocus = { _ in true }
        environment.performCommand = { _, command in
            dispatched.append(command)
            return .executed
        }
        environment.presentCommandFailure = { presentedMessages.append($0) }
        let focusSession = CommandPaletteFocusSession(environment: environment)
        let executor = CommandPaletteActionExecutor(environment: environment, focusSession: focusSession)
        let target = CommandPaletteFocusTarget(app: .init(app: app), focusedWindow: nil, focusedWindowID: nil)

        executor.perform(.command(fixture.controller, .raiseAllFloatingWindows, target))
        executor.cancelPendingCommand()
        frontmostApp = app
        executor.applicationActivated(pid: app.processIdentifier)
        XCTAssertTrue(dispatched.isEmpty)
        XCTAssertTrue(presentedMessages.isEmpty)
    }

    func testUnrelatedActivationCancelsCommandHandoff() {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let app = NSRunningApplication.current
        var frontmostApp: NSRunningApplication?
        var dispatched: [HotkeyCommand] = []
        var presentedMessages: [String] = []
        var environment = CommandPaletteEnvironment()
        environment.ownProcessIdentifier = { -1 }
        environment.runningApplication = { pid in pid == app.processIdentifier ? app : nil }
        environment.frontmostApplication = { frontmostApp }
        environment.restoreCommandFocus = { _ in true }
        environment.performCommand = { _, command in
            dispatched.append(command)
            return .executed
        }
        environment.presentCommandFailure = { presentedMessages.append($0) }
        let focusSession = CommandPaletteFocusSession(environment: environment)
        let executor = CommandPaletteActionExecutor(environment: environment, focusSession: focusSession)
        let target = CommandPaletteFocusTarget(app: .init(app: app), focusedWindow: nil, focusedWindowID: nil)

        executor.perform(.command(fixture.controller, .raiseAllFloatingWindows, target))
        executor.applicationActivated(pid: app.processIdentifier + 1)
        frontmostApp = app
        executor.applicationActivated(pid: app.processIdentifier)
        XCTAssertTrue(dispatched.isEmpty)
        XCTAssertEqual(presentedMessages, ["Focus moved to another app."])
    }

    func testUnavailableCommandTargetReportsFailureWithoutRetargeting() {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let app = NSRunningApplication.current
        var dispatched = false
        var presentedMessages: [String] = []
        var environment = CommandPaletteEnvironment()
        environment.ownProcessIdentifier = { -1 }
        environment.runningApplication = { _ in nil }
        environment.performCommand = { _, _ in
            dispatched = true
            return .executed
        }
        environment.presentCommandFailure = { presentedMessages.append($0) }
        let focusSession = CommandPaletteFocusSession(environment: environment)
        let executor = CommandPaletteActionExecutor(environment: environment, focusSession: focusSession)
        let target = CommandPaletteFocusTarget(app: .init(app: app), focusedWindow: nil, focusedWindowID: nil)

        executor.perform(.command(fixture.controller, .raiseAllFloatingWindows, target))

        XCTAssertFalse(dispatched)
        XCTAssertEqual(presentedMessages, ["The original app is no longer available."])
    }

    func testCommandDispatcherFailureIsReported() {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        var presentedMessages: [String] = []
        var environment = CommandPaletteEnvironment()
        environment.performCommand = { _, _ in .windowActionFailed }
        environment.presentCommandFailure = { presentedMessages.append($0) }
        let focusSession = CommandPaletteFocusSession(environment: environment)
        let executor = CommandPaletteActionExecutor(environment: environment, focusSession: focusSession)

        executor.perform(.command(fixture.controller, .windowState(.close), nil))

        XCTAssertEqual(presentedMessages, ["The command could not be completed."])
    }

    func testUnreachableWorkspaceCommandsOnOneMonitorStaySilent() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let controller = fixture.controller
        let manager = controller.workspaceManager
        let monitor = try XCTUnwrap(manager.monitors.first)
        manager.applyMonitorConfigurationChange([monitor])
        manager.applySettings()
        let workspace = try XCTUnwrap(manager.activeWorkspaceOrFirst(on: monitor.id))
        let pid = ProcessInfo.processInfo.processIdentifier
        let windowID = Int(pid)
        let window = manager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: windowID),
            pid: pid, windowId: windowID, to: workspace.id
        )
        XCTAssertTrue(manager.setManagedFocus(window, in: workspace.id))
        let names = controller.settings.workspaces.configurations.map(\.name)
        let unused = try XCTUnwrap(Int(WorkspaceIDPolicy.lowestUnusedRawID(in: names)))
        let missingSlot = names.count + 1
        var failures: [String] = []
        var results: [ExternalCommandResult] = []
        var environment = CommandPaletteEnvironment()
        environment.presentCommandFailure = { failures.append($0) }
        environment.performCommand = { controller, command in
            let result = controller.commandHandler.performCommand(command)
            results.append(result)
            return result
        }
        let executor = CommandPaletteActionExecutor(
            environment: environment, focusSession: CommandPaletteFocusSession(environment: environment)
        )
        let commands: [HotkeyCommand] = [
            .workspace(.moveToMonitor(.right)), .workspace(.switchTo(unused - 1)), .workspace(.switchSlot(missingSlot))
        ]
        for command in commands { executor.perform(.command(controller, command, nil)) }
        XCTAssertEqual(results, commands.map { _ in .notFound })
        XCTAssertTrue(failures.isEmpty)
        controller.isEnabled = false
        executor.perform(.command(controller, commands[0], nil))
        XCTAssertEqual(results.last, .ignoredDisabled)
        XCTAssertEqual(failures, ["This feature is disabled."])
    }

    func testFailedWorkspaceSlotMoveIsSilentButAttachedWindowIsReported() {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        var result = ExternalCommandResult.workspaceStateConflict
        var failures: [String] = []
        var environment = CommandPaletteEnvironment()
        environment.presentCommandFailure = { failures.append($0) }
        environment.performCommand = { _, _ in result }
        let executor = CommandPaletteActionExecutor(
            environment: environment, focusSession: CommandPaletteFocusSession(environment: environment)
        )
        let firstSlot = 1
        let command = HotkeyCommand.workspace(.moveToSlot(firstSlot))
        executor.perform(.command(fixture.controller, command, nil))
        XCTAssertTrue(failures.isEmpty)
        result = .attachedWindow
        executor.perform(.command(fixture.controller, command, nil))
        XCTAssertEqual(failures, ["Attached windows stay floating and follow their parent."])
    }

    func testCommandNoChangeDoesNotPresentFailure() {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        var presentedMessages: [String] = []
        var environment = CommandPaletteEnvironment()
        environment.performCommand = { _, _ in .noChange }
        environment.presentCommandFailure = { presentedMessages.append($0) }
        let focusSession = CommandPaletteFocusSession(environment: environment)
        let executor = CommandPaletteActionExecutor(environment: environment, focusSession: focusSession)

        executor.perform(.command(fixture.controller, .raiseAllFloatingWindows, nil))

        XCTAssertTrue(presentedMessages.isEmpty)
    }

    func testShellPrewarmWaitsUntilThePaletteCloses() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let manager = fixture.controller.workspaceBarManager
        _ = try fixture.show()
        let shown = try XCTUnwrap(fixture.palette.presentation.shell)
        let host = makePaletteHost(fixture.root)
        manager.shellHost = host
        defer { manager.shellHost = nil }
        XCTAssertNotEqual(host.config, shown.config)
        fixture.palette.prewarmShell(from: manager)
        XCTAssertTrue(fixture.palette.presentation.shell === shown)
        fixture.palette.toggle(wmController: fixture.controller)
        XCTAssertFalse(fixture.palette.isVisible)
        let rebuilt = try XCTUnwrap(fixture.palette.presentation.shell)
        XCTAssertFalse(rebuilt === shown)
        XCTAssertEqual(rebuilt.config, host.config)
    }

    func testShellRebuildsWhenStyleFilesChangeAndWaitsUntilThePaletteCloses() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let host = makePaletteHost(fixture.root)
        XCTAssertEqual(try ShellStyleFixture.prepare(into: host.shellDirectory), [])
        host.config = ShellConfig.resolve(shellDirectory: host.shellDirectory)
        fixture.controller.workspaceBarManager.shellHost = host
        defer { fixture.controller.workspaceBarManager.shellHost = nil }
        let look = try XCTUnwrap(host.config.file("lib/look.luau"))
        func editLook() throws {
            let text = try String(contentsOf: look, encoding: .utf8)
            try (text + "\n").write(to: look, atomically: true, encoding: .utf8)
        }

        fixture.palette.prewarmShell(from: fixture.controller.workspaceBarManager)
        let original = try XCTUnwrap(fixture.palette.presentation.shell)
        fixture.palette.prewarmShell(from: fixture.controller.workspaceBarManager)
        XCTAssertTrue(fixture.palette.presentation.shell === original)

        try editLook()
        fixture.palette.prewarmShell(from: fixture.controller.workspaceBarManager)
        let updated = try XCTUnwrap(fixture.palette.presentation.shell)
        XCTAssertFalse(updated === original)

        _ = try fixture.show()
        XCTAssertTrue(fixture.palette.presentation.shell === updated)
        try editLook()
        fixture.palette.prewarmShell(from: fixture.controller.workspaceBarManager)
        XCTAssertTrue(fixture.palette.presentation.shell === updated)
        fixture.palette.toggle(wmController: fixture.controller)
        XCTAssertFalse(fixture.palette.isVisible)
        let reopened = try XCTUnwrap(fixture.palette.presentation.shell)
        XCTAssertFalse(reopened === updated)
    }

    func testShellPaletteUsesTheSelectedStyleWithTheBarOff() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let manager = fixture.controller.workspaceBarManager
        XCTAssertNil(manager.shellHost)
        let shellDirectory = manager.shellConfiguration.shellDirectory
        XCTAssertEqual(try ShellStyleFixture.prepare(into: shellDirectory), [])
        let profile = try XCTUnwrap(ShellStyleFixture.names().first)
        XCTAssertTrue(try ShellProfiles.select(profile, in: shellDirectory))
        let managed = shellDirectory.appendingPathComponent(
            "\(ShellDefaults.profile)/widgets/\(ShellWidgetHost.commandPaletteWidget)", isDirectory: true
        )
        try FileManager.default.removeItem(at: managed)
        manager.shellConfigurationSaved(ShellConfig.resolve(shellDirectory: shellDirectory))
        fixture.palette.prewarmShell(from: manager)
        let shell = try XCTUnwrap(fixture.palette.presentation.shell)
        XCTAssertEqual(shell.config.profile, profile)
        XCTAssertFalse(shell.fallback)
        XCTAssertTrue(FileManager.default.fileExists(atPath: managed.appendingPathComponent("init.luau").path))
        try awaitPaletteTree(shell) { shell.hasTree }
    }

    func testShellChromeStaysHiddenUntilTheFirstTreeArrives() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        fixture.palette.prewarmShell(from: fixture.controller.workspaceBarManager)
        let shell = try XCTUnwrap(fixture.palette.presentation.shell)
        let firstTree = expectation(description: "The palette widget delivers its first tree")
        let applyChrome = shell.onTree
        shell.onTree = {
            applyChrome?()
            firstTree.fulfill()
        }
        fixture.palette.syncShellContent()
        XCTAssertFalse(shell.hasTree)
        XCTAssertTrue(shell.chrome.effectView.isHidden)
        XCTAssertTrue(shell.chrome.glassView.isHidden)
        wait(for: [firstTree], timeout: failureBound)
        XCTAssertTrue(shell.hasTree)
        XCTAssertEqual(shell.chrome.glassView.isHidden, !shell.surface.chrome.glass)
        XCTAssertEqual(shell.chrome.effectView.isHidden, shell.surface.chrome.glass || shell.surface.chrome.clear)
    }

    func testShellCommandRowsMatchTheListAndGroupOnlyWithoutAQuery() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        _ = try fixture.show()
        fixture.palette.selectMode(.commands)
        let size = wholeCommandListSize(fixture)
        let items = Dictionary(uniqueKeysWithValues: fixture.palette.commandItems.map { ($0.id, $0) })
        guard case let .command(selectedID)? = fixture.palette.selectedItemID else {
            return XCTFail("Commands mode opens with a command selected")
        }

        let grouped = fixture.palette.shellData(size: size)
        var sections: [(ShellCommandPaletteRowKind, String)] = []
        for category in HotkeyCategory.allCases {
            let members = fixture.palette.commandItems.filter { $0.spec.category == category }
            guard !members.isEmpty else { continue }
            sections.append((.heading, category.localizedDisplayName))
            sections += members.map { (.command, $0.spec.title) }
        }
        XCTAssertEqual(grouped.first, 0)
        XCTAssertEqual(grouped.rows.map(\.kind), sections.map(\.0))
        XCTAssertEqual(grouped.rows.map(\.title), sections.map(\.1))
        XCTAssertEqual(grouped.rows.filter(\.selected).map(\.id), [selectedID])
        XCTAssertEqual(grouped.selected, selectedID)
        XCTAssertEqual(grouped.total, grouped.rows.count)
        XCTAssertTrue(grouped.rows.allSatisfy { $0.kind != .heading || (!$0.enabled && $0.badges.isEmpty) })
        let commands = grouped.rows.filter { $0.kind == .command }
        XCTAssertTrue(commands.contains { !$0.enabled })
        XCTAssertTrue(commands.contains { $0.badges.contains { $0.tone == .shortcutMuted } })
        for row in commands {
            let item = try XCTUnwrap(items[row.id])
            XCTAssertEqual(row.subtitle, "")
            XCTAssertEqual(row.enabled, item.isLayoutCompatible)
            XCTAssertEqual(row.badges, [
                .init(
                    text: item.spec.layoutCompatibility.localizedDisplayName,
                    tone: item.isLayoutCompatible ? .neutral : .warning,
                    symbol: nil
                ),
                .init(text: item.shortcut, tone: item.hasShortcut ? .shortcut : .shortcutMuted, symbol: nil)
            ])
        }

        for query in [".", "focus"] {
            fixture.palette.searchText = query
            let flat = fixture.palette.shellData(size: size)
            XCTAssertEqual(flat.rows.map(\.id), fixture.palette.filteredCommandItems.map(\.id), query)
            XCTAssertEqual(
                flat.rows.map(\.subtitle),
                fixture.palette.filteredCommandItems.map(\.spec.category.localizedDisplayName),
                query
            )
        }
    }

    func testShellActivateRunsOnlyEnabledCommandRows() throws {
        var dispatched: [HotkeyCommand] = []
        let fixture = CommandPaletteFocusFixture { environment in
            environment.performCommand = { _, command in
                dispatched.append(command)
                return .executed
            }
        }
        defer { fixture.cleanup() }
        _ = try fixture.show()
        fixture.palette.selectMode(.commands)
        fixture.palette.expandResults()
        let rows = fixture.palette.shellData(size: wholeCommandListSize(fixture)).rows
        let disabled = rows.filter { !$0.enabled }
        XCTAssertTrue(disabled.contains { $0.kind == .heading })
        XCTAssertTrue(disabled.contains { $0.kind == .command })
        let selection = fixture.palette.selectedItemID
        for row in disabled {
            fixture.palette.performShellCommand("activate " + row.id)
        }
        XCTAssertTrue(dispatched.isEmpty)
        XCTAssertEqual(fixture.palette.selectedItemID, selection)
        XCTAssertTrue(fixture.palette.isVisible)

        let target = try XCTUnwrap(fixture.palette.commandItems.first { $0.spec.command == .raiseAllFloatingWindows })
        fixture.palette.performShellCommand("activate " + target.id)
        XCTAssertEqual(dispatched, [target.spec.command])
        XCTAssertFalse(fixture.palette.isVisible)
    }

    private func wholeCommandListSize(_ fixture: CommandPaletteFocusFixture) -> CGSize {
        XCTAssertEqual(fixture.palette.presentation.shell?.rowWindow.viewport, 0)
        let entries = fixture.palette.commandItems.count + HotkeyCategory.allCases.count
        return CGSize(
            width: fixture.palette.presentation.shellLayoutSize(expanded: true).width,
            height: CGFloat(entries) * CGFloat(CommandPaletteRowWindow.shortestRow)
        )
    }

    private static let longListCount = 200
    private static let longListProcess: pid_t = 92_011

    private func paletteRowFullyVisible(_ shell: CommandPaletteShellPresenter, _ id: String) -> Bool {
        guard let row = shell.surface.layout.handle(forKey: id),
              let list = shell.surface.layout.handle(forKey: CommandPaletteShellPresenter.resultsKey)
        else { return false }
        let frame = shell.surface.layout.core.absoluteFrame(of: row)
        let viewport = shell.surface.layout.core.absoluteFrame(of: list)
        return frame.y >= viewport.y && frame.y + frame.height <= viewport.y + viewport.height
    }

    private func scrollPaletteToEnd(_ shell: CommandPaletteShellPresenter, ids: [String]) throws {
        let list = try XCTUnwrap(shell.surface.layout.handle(forKey: CommandPaletteShellPresenter.resultsKey))
        let listFrame = CGRect(shell.surface.layout.core.absoluteFrame(of: list))
        let listLength = ids.reduce(Float(0)) { $0 + shell.rowWindow.advance(of: $1) }
        XCTAssertTrue(shell.surface.scroll(
            at: CGPoint(x: listFrame.midX, y: listFrame.midY),
            event: ShellEvent(button: .none),
            content: CGPoint(x: 0, y: CGFloat(listLength))
        ))
        try awaitPaletteTree(shell) {
            paletteRowFullyVisible(shell, ids[ids.count - 1]) && paletteSettled(shell, ids: ids)
        }
    }

    private func paletteSettled(_ shell: CommandPaletteShellPresenter, ids: [String]) -> Bool {
        guard let published = shell.published, shell.rowWindow.viewport > 0, shell.drawsPublishedList() else {
            return false
        }
        let slice = shell.slice(ids: ids, selected: nil, limit: Float(published.height))
        return published.first == slice.range.lowerBound && published.rows.count == slice.range.count
            && Float(published.before) == slice.before && Float(published.after) == slice.after
    }

    private func showAndWaitForEditing(_ fixture: CommandPaletteFocusFixture) async throws -> NSPanel {
        let panel = try fixture.show()
        await waitForSearchEditing(panel)
        return panel
    }

    private func waitForSearchEditing(_ panel: NSPanel) async {
        let editing = expectation(description: "Search becomes the first responder")
        let observation = panel.publisher(for: \.firstResponder, options: [.initial, .new])
            .first { $0 is NSTextView }
            .sink { _ in editing.fulfill() }
        await fulfillment(of: [editing], timeout: failureBound)
        observation.cancel()
    }
}

@MainActor
final class CommandPaletteFocusFixture {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("OmniWMPaletteFocusTests-\(UUID())")
    let controller: WMController
    let palette: CommandPaletteController
    let registry = OwnedWindowRegistry(surfaceCoordinator: SurfaceCoordinator())
    private(set) var panel: NSPanel?

    init(
        initialMode: CommandPaletteMode = .commands,
        animationsEnabled: Bool = false,
        configureEnvironment: ((inout CommandPaletteEnvironment) -> Void)? = nil
    ) {
        _ = NSApplication.shared
        let settings = SettingsStore(
            persistence: SettingsFilePersistence(
                directory: root.appendingPathComponent("config"),
                startWatching: false,
                deferSaves: false
            ),
            runtimeState: RuntimeStateStore(directory: root.appendingPathComponent("state"), deferSaves: false),
            autosaveEnabled: false
        )
        settings.commandPaletteLastMode = initialMode
        controller = WMController(
            settings: settings,
            diagnosticsDirectory: root.appendingPathComponent("diagnostics"),
            windowFocusOperations: WindowFocusOperations(
                activateApp: { _ in },
                focusSpecificWindow: { _, _, _ in },
                raiseWindow: { _ in }
            )
        )
        var environment = CommandPaletteEnvironment()
        environment.presentationShortcuts = { controller in
            PresentationShortcuts(bindings: controller.settings.hotkeyBindings)
        }
        environment.frontmostApplication = { nil }
        environment.runningApplication = { _ in nil }
        configureEnvironment?(&environment)
        palette = CommandPaletteController(
            motionPolicy: MotionPolicy(animationsEnabled: animationsEnabled),
            environment: environment,
            ownedWindowRegistry: registry
        )
    }

    func show(mode: CommandPaletteMode? = nil) throws -> NSPanel {
        palette.show(wmController: controller, mode: mode)
        let panel = try XCTUnwrap(NSApp.windows.first { $0.delegate === palette } as? NSPanel)
        panel.isReleasedWhenClosed = false
        self.panel = panel
        layout()
        return panel
    }

    func layout() {
        panel?.contentView?.needsLayout = true
        panel?.contentView?.layoutSubtreeIfNeeded()
        panel?.displayIfNeeded()
    }

    func insertText(_ text: String) throws {
        let panel = try XCTUnwrap(panel)
        let editor = try XCTUnwrap(
            panel.firstResponder as? NSTextView,
            "visible=\(palette.isVisible) key=\(panel.isKeyWindow) responder=\(String(describing: panel.firstResponder))"
        )
        XCTAssertTrue(editor.isFieldEditor)
        editor.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0))
    }

    func cleanup() {
        if palette.isVisible {
            palette.toggle(wmController: controller)
        }
        if let panel {
            registry.unregister(panel)
            panel.close()
            panel.contentView = nil
            panel.delegate = nil
        }
        try? FileManager.default.removeItem(at: root)
    }
}

extension XCTestCase {
    @MainActor
    func awaitPaletteTree(_ shell: CommandPaletteShellPresenter, until condition: () -> Bool) throws {
        let previous = shell.onTree
        defer { shell.onTree = previous }
        while !condition() {
            let tree = expectation(description: "The palette applies its next tree")
            shell.onTree = {
                shell.onTree = previous
                previous?()
                tree.fulfill()
            }
            guard XCTWaiter().wait(for: [tree], timeout: failureBound) == .completed else {
                XCTFail("The palette stopped applying trees before the expected state")
                return
            }
        }
    }

    @MainActor
    func makePaletteHost(_ root: URL) -> ShellWidgetHost {
        ShellWidgetHost(
            configDirectory: root.appendingPathComponent("config"),
            resources: ShellResources(motion: MotionPolicy(animationsEnabled: false)),
            resourceStore: ShellResourceStore(directory: root.appendingPathComponent("resources")),
            world: { ShellWorldData() },
            vars: { [:] },
            bars: { [:] },
            onLayoutChange: {},
            onCommand: { _, _ in },
            onMenu: { _ in },
            onPreview: { _ in },
            onDrag: { _ in },
            onPopoutChange: {},
            onTitleDemandChange: { _ in }
        )
    }
}

@MainActor
enum CommandPaletteTestShortcuts {
    static func chord(_ action: PaletteShortcut) throws -> KeyBinding {
        try XCTUnwrap(ActionCatalog.spec(for: .paletteShortcut(action))?.defaultBinding)
    }

    static func modifiers(_ chord: KeyBinding) -> NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: UInt(ModifierFlagMask.independentFlags(carbon: chord.modifiers)))
    }

    static func event(_ action: PaletteShortcut, characters: String = "") throws -> NSEvent {
        try event(chord(action), characters: characters)
    }

    static func event(_ chord: KeyBinding, characters: String = "") throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers(chord),
            timestamp: 0, windowNumber: 0, context: nil,
            characters: characters, charactersIgnoringModifiers: characters, isARepeat: false,
            keyCode: UInt16(chord.keyCode)
        ))
    }
}
