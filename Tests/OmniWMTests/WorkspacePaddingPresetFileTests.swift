// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class WorkspacePaddingPresetFileTests: XCTestCase {
    private let path = ["workspacePaddingPresets"]
    private let singleTop = "2160 / 3"
    private let wideTop = "2160 / 2"

    private var source: String {
        """
        return { workspacePaddingPresets = {
            { name = "Single", displays = { { id = "\(UUID().uuidString)", monitorName = "Ark", top = \(singleTop) } } },
            { name = "Wide", displays = { { id = "\(UUID().uuidString)", monitorName = "Ark", top = \(wideTop) } } },
        } }
        """
    }

    func testAddingAPresetKeepsTheFormulaPresetsFirstInTheFile() throws {
        let (settings, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let rows = settings.gaps.paddingPresets.indices.map(Optional.some)
        let added = WorkspacePaddingPresetEdits.nextName(in: settings.gaps.paddingPresets)

        settings.editList(at: path, keeping: rows + [nil]) {
            settings.gaps.paddingPresets.append(WorkspacePaddingPreset(name: added))
        }

        XCTAssertNil(settings.configNotice)
        let saved = try String(contentsOf: settings.settingsFileURL, encoding: .utf8)
        XCTAssertTrue(saved.contains(singleTop) && saved.contains(wideTop), saved)
        let names = try SettingsLuauDocument(Data(saved.utf8)).export.workspacePaddingPresets.map(\.name)
        XCTAssertEqual(names, ["Single", "Wide", added])
    }

    func testRenamingAPresetKeepsItsFormula() throws {
        let (settings, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        var presets = settings.gaps.paddingPresets
        var workspaces = settings.workspaces.configurations
        let renamed = "Roomy"
        XCTAssertTrue(WorkspacePaddingPresetEdits.rename(
            "Wide", to: renamed, presets: &presets, workspaces: &workspaces
        ))

        settings.editList(at: path, keeping: presets.indices.map(Optional.some)) {
            settings.gaps.paddingPresets = presets
        }

        XCTAssertNil(settings.configNotice)
        let saved = try String(contentsOf: settings.settingsFileURL, encoding: .utf8)
        XCTAssertTrue(saved.contains(singleTop) && saved.contains(wideTop), saved)
        let names = try SettingsLuauDocument(Data(saved.utf8)).export.workspacePaddingPresets.map(\.name)
        XCTAssertEqual(names, ["Single", renamed])
    }

    func testRemovingAPresetKeepsTheOtherFormula() throws {
        let (settings, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let confirmation = settings.formulaConfirmation
        confirmation.canPresent = { true }

        settings.editList(at: path, keeping: [1]) {
            settings.gaps.paddingPresets.remove(at: 0)
        }
        let question = try XCTUnwrap(confirmation.question)
        confirmation.answer(question.id, replace: true)

        XCTAssertNil(settings.configNotice)
        let saved = try String(contentsOf: settings.settingsFileURL, encoding: .utf8)
        XCTAssertFalse(saved.contains(singleTop), saved)
        XCTAssertTrue(saved.contains(wideTop), saved)
        let names = try SettingsLuauDocument(Data(saved.utf8)).export.workspacePaddingPresets.map(\.name)
        XCTAssertEqual(names, ["Wide"])
    }

    func testEditingOneMarginKeepsTheOtherFormulas() throws {
        let (settings, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let left = 640.0
        let rows = settings.gaps.paddingPresets.indices.map(Optional.some)

        settings.editList(at: path, keeping: rows) {
            settings.gaps.paddingPresets[0].displays[0].left = left
        }

        XCTAssertNil(settings.configNotice)
        let saved = try String(contentsOf: settings.settingsFileURL, encoding: .utf8)
        XCTAssertTrue(saved.contains(singleTop) && saved.contains(wideTop), saved)
        let presets = try SettingsLuauDocument(Data(saved.utf8)).export.workspacePaddingPresets
        XCTAssertEqual(presets.map(\.name), ["Single", "Wide"])
        XCTAssertEqual(presets.first?.displays.first?.left, left)
    }

    private func makeStore() throws -> (SettingsStore, URL) {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let storage = SettingsFilePersistence(directory: directory, startWatching: false, deferSaves: false)
        try Data(source.utf8).write(to: storage.fileURL)
        return (SettingsStore(persistence: storage, runtimeState: RuntimeStateStore(directory: directory)), directory)
    }
}
