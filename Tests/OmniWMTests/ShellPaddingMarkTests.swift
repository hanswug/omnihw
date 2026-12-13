// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
@testable import OmniWM
import XCTest

@MainActor
final class ShellPaddingMarkTests: XCTestCase {
    private let marks: [(ActiveLayoutKind, String, String)] = [
        (.niri, "rectangle.split.3x1", "Niri (Scrolling)"),
        (.dwindle, "rectangle.split.2x2", "Dwindle (BSP)")
    ]

    private func render(layout: ActiveLayoutKind, padding: String?) throws -> ShellRenderedWidget {
        let widget = try ShellRenderedWidget("omniwm")
        var data = ShellBarData()
        data.layout = layout
        data.padding = padding
        widget.render(data)
        return widget
    }

    private func symbols(_ widget: ShellRenderedWidget) -> [String] {
        widget.tree().filter { $0.kind == .symbol }.map { widget.text.string($0.content.text) }
    }

    func testTheLayoutMarkIsOutlinedWithoutAPreset() throws {
        for (layout, symbol, name) in marks {
            let widget = try render(layout: layout, padding: nil)
            XCTAssertTrue(symbols(widget).contains(symbol), "\(layout)")
            XCTAssertTrue(widget.strings().contains(name), "\(layout)")
        }
    }

    func testAPresetFillsTheLayoutMarkAndNamesItInTheHelp() throws {
        let preset = "Single"
        for (layout, symbol, name) in marks {
            let widget = try render(layout: layout, padding: preset)
            XCTAssertTrue(symbols(widget).contains(symbol + ".fill"), "\(layout)")
            XCTAssertFalse(symbols(widget).contains(symbol), "\(layout)")
            XCTAssertTrue(widget.strings().contains("\(name) · \(preset)"), "\(layout)")
        }
    }
}
