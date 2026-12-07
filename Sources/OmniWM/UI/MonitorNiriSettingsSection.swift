// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct MonitorNiriSettingsSection: View {
    @Bindable var settings: SettingsStore
    @Bindable var controller: WMController
    let monitor: MonitorOverrideTarget

    private func updateSetting(_ update: (inout MonitorNiriSettings) -> Void) {
        var ms = monitor.settings(in: settings.niri.monitorOverrides) ?? MonitorNiriSettings(monitorName: monitor.name)
        update(&ms)
        monitor.store(ms.hasOverrides ? ms : nil, in: &settings.niri.monitorOverrides)
        controller.updateMonitorNiriSettings()
    }

    var body: some View {
        let ms = monitor.settings(in: settings.niri.monitorOverrides)
        let row = ms?.id.uuidString
        let resolved = settings.niri.resolved(override: ms)
        let effectiveSpan = resolved.defaultContainerPrimarySpan ?? 1.0 / Double(resolved.visibleContainerCount)
        let spanMode = Binding<NiriDefaultSpanSettingsSection.Mode>(
            get: {
                switch monitor.settings(in: settings.niri.monitorOverrides)?.defaultContainerPrimarySpan {
                case nil: .useGlobal
                case .auto: .auto
                case .app: .app
                case .custom: .custom
                }
            },
            set: { mode in
                let span: NiriContainerPrimarySpanOverride? = switch mode {
                case .useGlobal: nil
                case .auto: .auto
                case .app: .app
                case .custom: .custom(effectiveSpan)
                }
                updateSetting { $0.defaultContainerPrimarySpan = span }
            }
        )
        let spanPercent = Binding(
            get: { Int((effectiveSpan * 100).rounded()) },
            set: { percent in
                updateSetting {
                    $0.defaultContainerPrimarySpan = .custom(Double(min(100, max(5, percent))) / 100.0)
                }
            }
        )

        Section("Niri Layout") {
            OverridableSlider(
                field: .init(
                    .monitorNiriOverrides,
                    row: row,
                    leaf: "visibleContainerCount",
                    "fitToVisibleContainerCount"
                ),
                label: String(localized: "Visible Containers"),
                value: ms?.visibleContainerCount == nil && ms?.fitToVisibleContainerCount == nil
                    ? nil
                    : Double(PagesLock.visibleContainerCount(resolved.visibleContainerCount)),
                globalValue: Double(PagesLock.visibleContainerCount(settings.niri.visibleContainerCount)),
                range: 1 ... 5,
                step: 1,
                formatter: { "\(Int($0))" },
                onChange: { newValue in
                    updateSetting {
                        $0.fitToVisibleContainerCount = true
                        $0.visibleContainerCount = Int(newValue)
                    }
                },
                onReset: {
                    updateSetting {
                        $0.visibleContainerCount = nil
                        $0.fitToVisibleContainerCount = nil
                    }
                }
            )

            if monitor.monitor == nil, !resolved.fitsVisibleContainerCount, let count = ms?.visibleContainerCount {
                LabeledContent("Saved Visible Container Count", value: count.formatted())
            }

            OverridableToggle(
                field: .init(.monitorNiriOverrides, row: row, leaf: "infiniteLoop"),
                label: String(localized: "Infinite Loop Navigation"),
                value: ms?.infiniteLoop,
                globalValue: settings.niri.infiniteLoop,
                onChange: { newValue in updateSetting { $0.infiniteLoop = newValue } },
                onReset: { updateSetting { $0.infiniteLoop = nil } }
            )

            OverridablePicker(
                field: .init(.monitorNiriOverrides, row: row, leaf: "centerFocusedColumn"),
                label: String(localized: "Center Focused Column"),
                value: nil,
                globalValue: PagesLock.centerFocusedColumn,
                options: CenterFocusedColumn.allCases,
                displayName: { $0.localizedDisplayName },
                onChange: { newValue in updateSetting { $0.centerFocusedColumn = newValue } },
                onReset: { updateSetting { $0.centerFocusedColumn = nil } }
            )
            .lockedByPages()

            OverridableToggle(
                field: .init(.monitorNiriOverrides, row: row, leaf: "alwaysCenterSingleColumn"),
                label: String(localized: "Always Center Single Column"),
                value: nil,
                globalValue: PagesLock.alwaysCenterSingleColumn,
                onChange: { newValue in updateSetting { $0.alwaysCenterSingleColumn = newValue } },
                onReset: { updateSetting { $0.alwaysCenterSingleColumn = nil } }
            )
            .lockedByPages()

            OverridableToggle(
                field: .init(.monitorNiriOverrides, row: row, leaf: "allowOverscroll"),
                label: String(localized: "Allow Overscroll"),
                value: nil,
                globalValue: false,
                onChange: { newValue in updateSetting { $0.allowOverscroll = newValue } },
                onReset: { updateSetting { $0.allowOverscroll = nil } }
            )
            .lockedByPages()

            OverridableSlider(
                field: .init(.monitorNiriOverrides, row: row, leaf: "overscrollVisibleStripPercent"),
                label: String(localized: "Overscroll Visible Strip"),
                value: ms?.overscrollVisibleStripPercent.map(Double.init),
                globalValue: Double(settings.niri.overscrollVisibleStripPercent),
                range: 1 ... 100,
                step: 1,
                formatter: { "\(Int($0))%" },
                onChange: { newValue in updateSetting { $0.overscrollVisibleStripPercent = Int(newValue) } },
                onReset: { updateSetting { $0.overscrollVisibleStripPercent = nil } }
            )
            .lockedByPages()

            SingleWindowFitControls(
                label: String(localized: "Single Window"),
                field: .monitorNiriOverrides,
                row: row,
                fit: PagesLock.singleWindowFit,
                modes: SingleWindowFit.niriModes,
                isOverridden: false,
                onChange: { newValue in updateSetting { $0.singleWindowFit = newValue } },
                onReset: { updateSetting { $0.singleWindowFit = nil } }
            )
            .lockedByPages()

            OverridableSlider(
                field: .init(.monitorNiriOverrides, row: row, leaf: "edgePeekPercent"),
                label: String(localized: "Peripheral Vision"),
                value: nil,
                globalValue: 0,
                range: 0 ... 10,
                step: 0.5,
                formatter: { $0.formatted(.number.precision(.fractionLength(0 ... 1))) + "%" },
                onChange: { newValue in updateSetting { $0.edgePeekPercent = newValue } },
                onReset: { updateSetting { $0.edgePeekPercent = nil } }
            )
            .lockedByPages()

            SettingsCaption(PagesLockedText.scrolling)
        }
        .id("Niri Layout")

        NiriDefaultSpanSettingsSection(allowsGlobal: true, row: row, mode: spanMode, percent: spanPercent)
    }
}
