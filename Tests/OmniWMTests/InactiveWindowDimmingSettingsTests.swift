// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
import Foundation
@testable import OmniWM
import OmniWMAutomation
import XCTest

@MainActor
final class InactiveWindowDimmingSettingsTests: XCTestCase {
    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("InactiveWindowDimmingSettingsTests-\(UUID().uuidString)", isDirectory: true)
    }

    private func monitor(_ displayId: CGDirectDisplayID) -> Monitor {
        let frame = CGRect(origin: .zero, size: CGSize(width: 1600, height: 1000))
        return Monitor(
            id: .init(displayId: displayId), displayId: displayId, frame: frame, visibleFrame: frame,
            hasNotch: false, name: "Display \(displayId)", displayUUID: UUID().uuidString
        )
    }

    func testFocusFeedbackDefaultsToBorderAndEveryModeRoundTripsThroughLuau() throws {
        XCTAssertEqual(SettingsExport.defaults().borders.focusFeedback, .border)
        for mode in IPCFocusFeedbackMode.allCases {
            var export = SettingsExport.defaults()
            export.borders.focusFeedback = mode
            let data = try SettingsLuauDocument.initialSource(export)
            XCTAssertEqual(try SettingsLuauFixture.decode(data).borders.focusFeedback, mode)
        }
    }

    func testTheRetiredEnabledFlagsAreRejected() throws {
        for path in [["borders", "enabled"], ["borders", "inactiveWindowDimming", "enabled"]] {
            var root = try SettingsLuauValue.record(SettingsLuauFixture.fields())
            if path.count == 3 {
                root.set(.record(["enabled": .boolean(true)]), at: path.dropLast())
            } else {
                root.set(.boolean(true), at: path[...])
            }
            guard case let .record(fields) = root else { return XCTFail("Expected a settings record") }
            XCTAssertThrowsError(try SettingsLuauFixture.decode(SettingsLuauFixture.source(fields)), "\(path)")
        }
    }

    func testDimmingDefaultsAndBothStrengthsRoundTripThroughLuau() throws {
        let defaults = try XCTUnwrap(SettingsExport.defaults().borders.inactiveWindowDimming)
        XCTAssertEqual(defaults, InactiveWindowDimming.default)
        var export = SettingsExport.defaults()
        let range = InactiveWindowDimming.strengthRange
        let custom = InactiveWindowDimming(darkModeStrength: range.upperBound, lightModeStrength: range.lowerBound)
        export.borders.inactiveWindowDimming = custom

        let data = try SettingsLuauDocument.initialSource(export)

        XCTAssertNotNil(try SettingsLuauFixture.fields(in: data)["borders"]?["inactiveWindowDimming"])
        XCTAssertEqual(try SettingsLuauFixture.decode(data).borders.inactiveWindowDimming, custom)
    }

    func testPartialDimmingTableTakesTheOtherStrengthFromDefaults() throws {
        let range = InactiveWindowDimming.strengthRange
        var root = try SettingsLuauValue.record(SettingsLuauFixture.fields())
        root.set(
            .record(["darkModeStrength": .number(range.upperBound)]),
            at: ["borders", "inactiveWindowDimming"][...]
        )
        guard case let .record(fields) = root else { return XCTFail("Expected a settings record") }

        let decoded = try XCTUnwrap(
            SettingsLuauFixture.decode(SettingsLuauFixture.source(fields)).borders.inactiveWindowDimming
        )

        var expected = InactiveWindowDimming.default
        expected.darkModeStrength = range.upperBound
        XCTAssertEqual(decoded, expected)
    }

    func testTheStrengthFollowsTheAppearance() {
        let dimming = InactiveWindowDimming(darkModeStrength: 0.8, lightModeStrength: 0.5)
        XCTAssertEqual(dimming.strength(darkAppearance: true), dimming.darkModeStrength)
        XCTAssertEqual(dimming.strength(darkAppearance: false), dimming.lightModeStrength)
    }

    func testStrengthsAreClampedAndNonFiniteValuesKeepThePreviousStrength() {
        let settings = BorderSettings()
        let range = InactiveWindowDimming.strengthRange
        var values = SettingsExport.Borders.defaults()
        let kept = (range.lowerBound + range.upperBound) / 2

        values.inactiveWindowDimming?.darkModeStrength = range.upperBound.nextUp
        values.inactiveWindowDimming?.lightModeStrength = range.lowerBound.nextDown
        settings.apply(values)
        XCTAssertEqual(settings.inactiveWindowDimming.darkModeStrength, range.upperBound)
        XCTAssertEqual(settings.inactiveWindowDimming.lightModeStrength, range.lowerBound)
        values.inactiveWindowDimming?.darkModeStrength = kept
        values.inactiveWindowDimming?.lightModeStrength = kept
        settings.apply(values)
        values.inactiveWindowDimming?.darkModeStrength = .nan
        values.inactiveWindowDimming?.lightModeStrength = .infinity
        settings.apply(values)
        XCTAssertEqual(settings.inactiveWindowDimming.darkModeStrength, kept)
        XCTAssertEqual(settings.inactiveWindowDimming.lightModeStrength, kept)
        values.inactiveWindowDimming = nil
        settings.apply(values)
        XCTAssertEqual(settings.inactiveWindowDimming, .default)
    }

    func testDisplayOverridesRoundTripAndRowsWithoutOverridesAreDropped() throws {
        let display = monitor(916_001)
        let row = MonitorBorderSettings(
            monitorName: display.name, monitorDisplayUUID: display.displayUUID, inactiveWindowDimming: false
        )
        var export = SettingsExport.defaults()
        export.monitorBorderSettings = [row, MonitorBorderSettings(monitorName: display.name)]

        let data = try SettingsLuauDocument.initialSource(export)
        XCTAssertEqual(try SettingsLuauFixture.decode(data).monitorBorderSettings, export.monitorBorderSettings)

        let directory = temporaryDirectory()
        let settings = SettingsStore(
            persistence: SettingsFilePersistence(
                directory: directory.appendingPathComponent("config", isDirectory: true),
                startWatching: false,
                deferSaves: false
            ),
            runtimeState: RuntimeStateStore(
                directory: directory.appendingPathComponent("state", isDirectory: true),
                deferSaves: false
            ),
            autosaveEnabled: false
        )
        settings.applyExport(export)
        XCTAssertEqual(settings.borders.monitorOverrides, [row])
        XCTAssertEqual(settings.toExport().monitorBorderSettings, [row])
    }

    func testDisplayOverridesResolvePerDisplay() {
        let excluded = monitor(916_001)
        let other = monitor(916_002)
        let borders = BorderSettings()
        borders.monitorOverrides = [MonitorBorderSettings(
            monitorName: excluded.name, monitorDisplayUUID: excluded.displayUUID, inactiveWindowDimming: false
        )]
        XCTAssertFalse(borders.dimsInactiveWindows(on: excluded))
        XCTAssertTrue(borders.dimsInactiveWindows(on: other))

        borders.monitorOverrides = [MonitorBorderSettings(
            monitorName: other.name, monitorDisplayUUID: other.displayUUID, inactiveWindowDimming: true
        )]
        XCTAssertTrue(borders.dimsInactiveWindows(on: other))
        XCTAssertTrue(borders.dimsInactiveWindows(on: excluded))
    }

    func testDisplaySwitchStoresOnlyAnExclusionAndForgetsItWhenTurnedBackOn() throws {
        let borders = BorderSettings()
        borders.focusFeedback = .dim
        let connected = monitor(916_001)
        let display = MonitorOverrideTarget.connected(connected)
        XCTAssertTrue(borders.dimsInactiveWindows(on: display))

        borders.setDimsInactiveWindows(false, on: display)
        XCTAssertFalse(borders.dimsInactiveWindows(on: display))
        XCTAssertEqual(borders.monitorOverrides.map(\.inactiveWindowDimming), [false])
        XCTAssertFalse(borders.dimsInactiveWindows(on: connected))

        borders.setDimsInactiveWindows(true, on: display)
        XCTAssertTrue(borders.dimsInactiveWindows(on: display))
        XCTAssertEqual(borders.monitorOverrides, [])
        XCTAssertTrue(borders.dimsInactiveWindows(on: connected))

        let gone = monitor(916_002)
        borders.monitorOverrides = [MonitorBorderSettings(
            monitorName: gone.name, monitorDisplayUUID: gone.displayUUID, inactiveWindowDimming: false
        )]
        let saved = try XCTUnwrap(
            MonitorOverrideTarget.choices(monitors: [connected], layers: [borders.monitorOverrides]).last
        )
        XCTAssertNil(saved.monitor)
        XCTAssertFalse(borders.dimsInactiveWindows(on: saved))
        borders.setDimsInactiveWindows(true, on: saved)
        XCTAssertEqual(borders.monitorOverrides, [])
    }

    func testTheLegacyRestoreClearsTheRecordsOfTheBrightnessDimmer() {
        let store = RuntimeStateStore(directory: temporaryDirectory(), deferSaves: false)
        store.inactiveDimmingRecords = [InactiveDimmingRecord(windowId: 916_201, pid: 916_202, start: 916_203)]

        LegacyDimmingRestore.run(store)

        XCTAssertEqual(store.inactiveDimmingRecords, [])
    }

    func testRecoveryRecordsPersistAcrossLaunches() {
        let directory = temporaryDirectory()
        let store = RuntimeStateStore(directory: directory, deferSaves: false)
        let records = [InactiveDimmingRecord(windowId: 916_101, pid: 916_102, start: 916_103)]

        store.inactiveDimmingRecords = records

        XCTAssertGreaterThanOrEqual(store.persistedRevision, store.latestRevision)
        XCTAssertEqual(RuntimeStateStore(directory: directory, deferSaves: false).inactiveDimmingRecords, records)
    }
}
