// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class PagesLockTests: XCTestCase {
    private let scrollingCenter = CenterFocusedColumn.always
    private let scrollingFit = SingleWindowFit(mode: .containerPrimarySpan)
    private let scrollingPeekPercent = 20.0

    func testTheEngineSeesOnlyTheLockedValuesWhateverTheSettingsSay() throws {
        let (controller, settings, monitor) = try makeController()
        let engine = try XCTUnwrap(controller.niriEngine)

        for effective in [engine.globalResolvedSettings(), engine.effectiveSettings(for: monitor.id)] {
            XCTAssertEqual(effective.centerFocusedColumn, PagesLock.centerFocusedColumn)
            XCTAssertEqual(effective.alwaysCenterSingleColumn, PagesLock.alwaysCenterSingleColumn)
            XCTAssertEqual(effective.singleWindowFit, PagesLock.singleWindowFit)
            XCTAssertEqual(effective.edgeOverscroll, PagesLock.edgeOverscroll)
            XCTAssertNil(effective.edgePeekShare)
            XCTAssertTrue(effective.fitsVisibleContainerCount)
        }
        XCTAssertEqual(engine.shrinkToFit, PagesLock.shrinkToFit)
        XCTAssertTrue(engine.policies.fitsVisibleContainerCount)
        XCTAssertFalse(engine.policies.keepsStripEndsOnScreen)
        XCTAssertEqual(engine.effectiveSettings(for: monitor.id).visibleContainerCount, overrideCount)
        XCTAssertEqual(settings.niri.centerFocusedColumn, scrollingCenter)
        XCTAssertTrue(settings.niri.allowOverscroll)
        XCTAssertFalse(settings.niri.shrinkToFit)
        XCTAssertFalse(settings.niri.fitToVisibleContainerCount)
        XCTAssertTrue(settings.niri.keepStripEndsOnScreen)
        XCTAssertEqual(settings.niri.settings(for: monitor)?.centerFocusedColumn, scrollingCenter)
    }

    func testTheKeptSizesOptionsAreOffWhateverTheSettingsSay() throws {
        let (controller, settings, _) = try makeController()
        let engine = try XCTUnwrap(controller.niriEngine)
        XCTAssertFalse(engine.policies.keepsSizeOnUnstack)
        XCTAssertFalse(engine.policies.keepsSizesOnDisplayMove)

        XCTAssertTrue(settings.niri.keepSizeOnUnstack)
        XCTAssertTrue(settings.niri.keepSizesOnDisplayMove)
        XCTAssertTrue(settings.niri.keepSizesOnSettingsChange)
    }

    func testNewColumnsAreAlwaysAutoWhateverTheSettingsSay() throws {
        let (controller, settings, monitor) = try makeController()
        let engine = try XCTUnwrap(controller.niriEngine)
        settings.niri.defaultContainerPrimarySpan = changedSpan
        controller.updateNiriConfig(defaultContainerPrimarySpan: changedSpan)
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "1"))
        let globalCount = PagesLock.visibleContainerCount(settings.niri.visibleContainerCount)

        XCTAssertEqual(engine.resolvedContainerResetPrimarySpan(for: monitor.id).proportion, 1 / CGFloat(overrideCount))
        XCTAssertEqual(engine.resolvedContainerResetPrimarySpan(for: nil).proportion, 1 / CGFloat(globalCount))
        XCTAssertNil(engine.resolvedContainerResetPrimarySpan(for: nil).presetWidthIdx)
        XCTAssertFalse(engine.keepsEnteringWindowWidth(
            opening: true, hasRuleWidth: false, keepsExistingWidth: false, in: workspaceId
        ))
        XCTAssertEqual(settings.niri.defaultContainerPrimarySpan, changedSpan)
        XCTAssertTrue(settings.niri.opensNewWindowsAtAppWidth)
        XCTAssertEqual(settings.niri.settings(for: monitor)?.defaultContainerPrimarySpan, .app)
    }

    func testClickFocusWithoutScrollingIsOffWhateverTheSettingsSay() throws {
        let (_, settings, _) = try makeController()
        XCTAssertFalse(PagesLock.clickFocusWithoutScrolling)
        XCTAssertTrue(settings.focus.clickFocusWithoutScrolling)
    }

    func testDwindleKeepsSingleWindowFitAtFillGloballyAndPerDisplay() throws {
        let (controller, settings, monitor) = try makeController()
        var override = settings.dwindle.settings(for: monitor) ?? MonitorDwindleSettings(monitorName: monitor.name)
        override.singleWindowFit = scrollingFit
        settings.dwindle.update(override, for: monitor)
        controller.dwindleLayoutHandler.updateDwindleConfig(singleWindowFit: scrollingFit)

        XCTAssertEqual(controller.resolvedDwindleSettings(for: monitor).singleWindowFit, PagesLock.singleWindowFit)
        XCTAssertEqual(try XCTUnwrap(controller.dwindleEngine).settings.singleWindowFit, PagesLock.singleWindowFit)
        XCTAssertEqual(settings.dwindle.settings(for: monitor)?.singleWindowFit, scrollingFit)
    }

    func testTheBarShowsTheCountEvenWhenTheStoredCapIsOff() throws {
        let (_, settings, monitor) = try makeController()
        XCTAssertFalse(settings.niri.fitToVisibleContainerCount)
        XCTAssertEqual(settings.niri.visibleContainerCountUntracked(for: monitor), overrideCount)
    }

    func testANewInstallStartsInTheLockedState() {
        let defaults = SettingsExport.Niri.defaults()
        XCTAssertEqual(defaults.visibleContainerCount, PagesLock.minimumVisibleContainerCount)
        XCTAssertEqual(defaults.fitToVisibleContainerCount, true)
    }

    private let overrideCount = 3
    private let storedSpan = 0.7
    private let changedSpan = 0.6

    private func makeController() throws -> (WMController, SettingsStore, Monitor) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMPagesLockTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.niri.centerFocusedColumn = scrollingCenter
        settings.niri.alwaysCenterSingleColumn = true
        settings.niri.singleWindowFit = scrollingFit
        settings.niri.allowOverscroll = true
        settings.niri.edgePeekPercent = scrollingPeekPercent
        settings.niri.shrinkToFit = false
        settings.niri.fitToVisibleContainerCount = false
        settings.niri.keepStripEndsOnScreen = true
        settings.niri.keepSizeOnUnstack = true
        settings.niri.keepSizesOnDisplayMove = true
        settings.niri.keepSizesOnSettingsChange = true
        settings.niri.defaultContainerPrimarySpan = storedSpan
        settings.niri.opensNewWindowsAtAppWidth = true
        settings.focus.clickFocusWithoutScrolling = true
        settings.quakeTerminal.enabled = false
        let frame = CGRect(x: 0, y: 0, width: 1600, height: 900)
        let monitor = Monitor(
            id: .init(displayId: 9_303), displayId: 9_303, frame: frame, visibleFrame: frame,
            hasNotch: false, name: "Lock"
        )
        var override = MonitorNiriSettings(monitorName: monitor.name)
        override.visibleContainerCount = overrideCount
        override.fitToVisibleContainerCount = false
        override.centerFocusedColumn = scrollingCenter
        override.allowOverscroll = true
        override.edgePeekPercent = scrollingPeekPercent
        override.singleWindowFit = scrollingFit
        override.defaultContainerPrimarySpan = .app
        settings.niri.update(override, for: monitor)
        settings.workspaces.configurations = [
            WorkspaceConfiguration(
                name: "1",
                monitorAssignment: .specificDisplay(OutputId(from: monitor)),
                layoutType: .niri
            )
        ]
        let controller = WMController(settings: settings)
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        controller.workspaceManager.applySettings()
        controller.applyPersistedSettings(settings, startServices: false)
        controller.syncMonitorsToNiriEngine()
        return (controller, settings, monitor)
    }
}
