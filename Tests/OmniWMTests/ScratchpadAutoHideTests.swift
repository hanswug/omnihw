// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class ScratchpadAutoHideTests: XCTestCase {
    func testAutoHideDefaultsOffAndRoundTripsThroughTheSettingsFile() throws {
        let settings = makeSettingsStore()
        XCTAssertFalse(settings.scratchpadAutoHide)
        settings.scratchpadAutoHide = true

        let data = try SettingsLuauDocument.initialSource(settings.toExport())
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("autoHide = true"))

        settings.scratchpadAutoHide = false
        settings.applyExport(try SettingsLuauDocument(data).export)
        XCTAssertTrue(settings.scratchpadAutoHide)
        XCTAssertTrue(settings.toExport().scratchpads.autoHide)

        let canonical = String(decoding: try SettingsLuauDocument.initialSource(.defaults()), as: UTF8.self)
        var lines = canonical.components(separatedBy: "\n")
        let block = try XCTUnwrap(lines.firstIndex { $0.trimmingCharacters(in: .whitespaces) == "scratchpads = {" })
        let line = try XCTUnwrap(
            lines[block...].firstIndex { $0.trimmingCharacters(in: .whitespaces).hasPrefix("autoHide = ") }
        )
        lines.remove(at: line)
        let result = try SettingsLuauDocument(Data(lines.joined(separator: "\n").utf8))
        XCTAssertFalse(result.export.scratchpads.autoHide)
    }

    private func makeSettingsStore() -> SettingsStore {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMScratchpadAutoHideTests-\(UUID().uuidString)", isDirectory: true)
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
