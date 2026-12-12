// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Carbon
@testable import OmniWM
import XCTest

@MainActor
final class CommandPaletteNativeMenuTests: XCTestCase {
    private final class FlippedView: NSView {
        override var isFlipped: Bool {
            true
        }
    }

    func testMenuAnchorUsesTheClickedControlInItsSurfaceCoordinates() throws {
        _ = NSApplication.shared
        let window = NSWindow(
            contentRect: CGRect(x: 140, y: 180, width: 500, height: 400),
            styleMask: .borderless, backing: .buffered, defer: true
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let root = NSView(frame: CGRect(origin: .zero, size: window.frame.size))
        let view = FlippedView(frame: CGRect(x: 20, y: 30, width: 300, height: 200))
        window.contentView = root
        root.addSubview(view)
        let control = CGRect(x: 25, y: 35, width: 50, height: 24)
        let screen = window.convertToScreen(view.convert(control, to: nil))
        let anchor = ShellAnchor(frame: screen, level: .normal)
        XCTAssertEqual(
            CommandPaletteNativeMenu.location(for: anchor, in: view),
            CGPoint(x: control.minX, y: control.maxY)
        )
        XCTAssertNil(CommandPaletteNativeMenu.location(for: anchor, in: NSView()))
    }

    private func actions(in items: [CommandPaletteNativeMenu.Item]) -> [CommandPaletteNativeMenu.Action] {
        items.compactMap { item in
            guard case let .action(_, action, _, _) = item else { return nil }
            return action
        }
    }
}
