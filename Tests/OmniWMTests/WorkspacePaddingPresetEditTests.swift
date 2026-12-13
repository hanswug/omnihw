// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
@testable import OmniWM
import XCTest

final class WorkspacePaddingPresetEditTests: XCTestCase {
    private let wide = "Wide"
    private let single = "Single"

    private func presets() -> [WorkspacePaddingPreset] {
        [WorkspacePaddingPreset(name: single), WorkspacePaddingPreset(name: wide)]
    }

    private func workspaces() -> [WorkspaceConfiguration] {
        [
            WorkspaceConfiguration(name: "1", monitorAssignment: .main, padding: wide),
            WorkspaceConfiguration(name: "2", monitorAssignment: .main, padding: single),
            WorkspaceConfiguration(name: "3", monitorAssignment: .main)
        ]
    }

    func testRenamingAPresetRewritesTheWorkspacesThatUseIt() {
        var presets = presets()
        var workspaces = workspaces()
        let renamed = "Roomy"

        XCTAssertTrue(WorkspacePaddingPresetEdits.rename(
            wide, to: " \(renamed) ", presets: &presets, workspaces: &workspaces
        ))

        XCTAssertEqual(presets.map(\.name), [single, renamed])
        XCTAssertEqual(workspaces.map(\.padding), [renamed, single, nil])
    }

    func testARenameToAnEmptyOrTakenNameChangesNothing() {
        var presets = presets()
        let original = workspaces()
        var workspaces = original
        for name in ["", "  ", single] {
            XCTAssertFalse(WorkspacePaddingPresetEdits.rename(
                wide, to: name, presets: &presets, workspaces: &workspaces
            ))
        }
        XCTAssertEqual(presets, self.presets())
        XCTAssertEqual(workspaces, original)
    }

    func testRemovingAPresetTakesItsWorkspacesBackToNone() throws {
        var presets = presets()
        var workspaces = workspaces()
        let index = try XCTUnwrap(presets.firstIndex { $0.name == wide })

        WorkspacePaddingPresetEdits.remove(at: index, presets: &presets, workspaces: &workspaces)

        XCTAssertEqual(presets.map(\.name), [single])
        XCTAssertEqual(workspaces.map(\.padding), [nil, single, nil])
    }

    func testRemovingOneOfTwoSameNamedPresetsKeepsTheWorkspaces() {
        var presets = presets() + [WorkspacePaddingPreset(name: wide)]
        let original = workspaces()
        var workspaces = original

        WorkspacePaddingPresetEdits.remove(at: presets.count - 1, presets: &presets, workspaces: &workspaces)

        XCTAssertEqual(workspaces, original)
    }

    @MainActor
    func testSearchFindsThePaddingPresetsSection() throws {
        let title = "Padding Presets"
        let result = try XCTUnwrap(SettingsSearchIndex.results(for: title).first { $0.title == title })
        XCTAssertEqual(result.route, SettingsRoute(section: .layouts, tab: "spacing", anchor: title))
    }

    func testNewPresetNamesSkipTakenOnes() {
        let taken = [WorkspacePaddingPreset(name: "Preset 2")]
        XCTAssertEqual(WorkspacePaddingPresetEdits.nextName(in: []), "Preset 1")
        XCTAssertEqual(WorkspacePaddingPresetEdits.nextName(in: taken), "Preset 3")
    }
}
