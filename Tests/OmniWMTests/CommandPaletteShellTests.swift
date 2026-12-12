// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
@testable import OmniWM
import OmniWMScriptHost
import OmniWMShellCore
import XCTest

@MainActor
final class CommandPaletteShellTests: XCTestCase {
    private static let fieldFrame = CGRect(x: 0, y: 0, width: 200, height: CommandPalettePanel.searchFieldHeight)

    @MainActor
    private final class Wallpaper {
        var image = ShellWallpaperPaletteTests.image([(0xE20030, 1)])
    }

    func testCommandPaletteStartsWallpaperSamplingWithTheBarAndIslandOff() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let controller = fixture.controller
        let manager = controller.workspaceBarManager
        let settings = controller.settings
        settings.workspaceBar.enabled = false
        settings.island.enabled = false
        manager.setup(controller: controller, settings: settings)
        let root = manager.shellConfiguration.shellDirectory
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        XCTAssertTrue(try ShellProfiles.selectTheme(ShellWallpaperPalette.themeName, in: root))
        let wallpaper = Wallpaper()
        manager.makeWallpaperPalette = { destination, scheme, onFailure in
            ShellWallpaperPaletteWriter(
                destination: destination, scheme: scheme,
                source: { { .capture(aerial: false) } },
                image: { _, _ in ShellWallpaperPalette.ScreenImage(wallpaper.image) },
                perform: { $0() }, deliver: { MainActor.assumeIsolated($0) }, onFailure: onFailure
            )
        }

        XCTAssertNotNil(manager.commandPaletteSource())
        XCTAssertNil(manager.shellHost)
        let writer = try XCTUnwrap(manager.wallpaperPalette)
        XCTAssertTrue(writer.isRechecking)
        let destination = root.appendingPathComponent("themes/wallpaper.luau")
        let pixels = ShellWallpaperPalette.pixels(of: wallpaper.image)
        XCTAssertEqual(
            try String(contentsOf: destination, encoding: .utf8),
            ShellWallpaperPalette.theme(pixels: pixels, scheme: .tonalSpot)
        )
    }

    func testBrokenStyleScriptFallsBackToTheBundledPalette() throws {
        let fixture = CommandPaletteFocusFixture()
        defer { fixture.cleanup() }
        let manager = fixture.controller.workspaceBarManager
        let shellDirectory = manager.shellConfiguration.shellDirectory
        XCTAssertEqual(try ShellStyleFixture.prepare(into: shellDirectory), [])
        let config = ShellConfig.resolve(shellDirectory: shellDirectory)
        let look = try XCTUnwrap(config.file("lib/look.luau"))
        try "return {".write(to: look, atomically: true, encoding: .utf8)
        manager.shellConfigurationSaved(config)
        fixture.palette.prewarmShell(from: manager)
        let shell = try XCTUnwrap(fixture.palette.presentation.shell)
        try awaitPaletteTree(shell) { shell.fallback && shell.hasTree }
        XCTAssertNotNil(shell.surface.layout.handle(forKey: CommandPaletteShellPresenter.queryKey))
        XCTAssertTrue(fixture.palette.presentation.shell === shell)
    }

    func testRepeatedRenderFailuresFallBackOnlyAtTheHostLimitAndResetOnSuccess() throws {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appendingPathComponent("widgets/\(ShellWidgetHost.commandPaletteWidget)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let script = folder.appendingPathComponent("init.luau")
        try """
        function render(ctx) return ui.row{} end
        function popout(ctx)
            local m = ctx.data.commandPalette
            if m and string.sub(m.query, 1, 4) == "fail" then error("palette test failure") end
            return ui.column{ ui.input{ key = "query", text = if m then m.query else "" } }
        end
        """.write(to: script, atomically: true, encoding: .utf8)
        let resources = ShellResources(motion: MotionPolicy(animationsEnabled: false))
        func source(_ widget: ShellWidgetSource, bundled: Bool) -> ShellCommandPaletteSource {
            ShellCommandPaletteSource(
                config: ShellConfig(), bundled: bundled, fingerprint: [:], source: widget, directories: [],
                resources: resources, permissions: ShellNetworkPermissions()
            )
        }
        let failing = try ShellWidgetSourceLoader.build(.init(
            name: ShellWidgetHost.commandPaletteWidget, shellDirectory: root, sourceURL: script,
            directories: [root], profile: "default"
        ))
        let bundled = try ShellRenderedWidget.bundledSource(ShellWidgetHost.commandPaletteWidget)
        let shell = CommandPaletteShellPresenter(
            source: source(failing, bundled: false), scale: 2, fieldFrame: Self.fieldFrame
        ) { source(bundled, bundled: true) }
        defer { shell.close() }
        try awaitPaletteTree(shell) { shell.hasTree }
        var data = ShellCommandPaletteData()
        data.open = true
        func fail(_ query: String) {
            let problem = expectation(description: "The widget reports the failure for \(query)")
            shell.onProblem = { _ in
                shell.onProblem = nil
                problem.fulfill()
            }
            data.query = query
            shell.publish(data)
            wait(for: [problem], timeout: failureBound)
            shell.onProblem = nil
        }

        for attempt in 1 ..< ShellWidgetHost.failureLimit {
            fail("fail \(attempt)")
        }
        XCTAssertFalse(shell.fallback)
        data.query = "ok"
        shell.publish(data)
        try awaitPaletteTree(shell) { shell.surface.layout.handle(forKey: CommandPaletteShellPresenter.queryKey)
            .map { shell.surface.text?.string(shell.surface.layout.core.content(of: $0).text) } == "ok"
        }
        for attempt in 1 ..< ShellWidgetHost.failureLimit {
            fail("fail again \(attempt)")
        }
        XCTAssertFalse(shell.fallback)
        let bundledTree = expectation(description: "The bundled palette delivers its first tree")
        shell.onTree = {
            shell.onTree = nil
            bundledTree.fulfill()
        }
        fail("fail at the limit")
        XCTAssertTrue(shell.fallback)
        wait(for: [bundledTree], timeout: failureBound)
        XCTAssertNotNil(shell.surface.layout.handle(forKey: CommandPaletteShellPresenter.queryKey))
    }
}
