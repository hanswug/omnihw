// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct CenterFloatingWindowSection: View {
    @Bindable var settings: SettingsStore

    var body: some View {
        Section {
            SettingsSliderRow(
                field: .init(.centerFloatingWindowWidthPercent),
                label: "Width",
                value: $settings.centerFloatingWindow.widthPercent,
                range: SettingsExport.CenterFloatingWindow.percentRange,
                step: 5,
                valueText: "\(Int(settings.centerFloatingWindow.widthPercent))%"
            )
            .id("Center Floating Window Width")
            SettingsSliderRow(
                field: .init(.centerFloatingWindowHeightPercent),
                label: "Height",
                value: $settings.centerFloatingWindow.heightPercent,
                range: SettingsExport.CenterFloatingWindow.percentRange,
                step: 5,
                valueText: "\(Int(settings.centerFloatingWindow.heightPercent))%"
            )
            .id("Center Floating Window Height")
            SettingsCaption(
                "Size and Center Floating Window sizes the focused floating window to this share of its workspace's area (margins, padding preset and bar included) and centers it there. Center Floating Window and Center Floating Window at Bottom keep its size."
            )
            Toggle(isOn: $settings.centerFloatingWindow.newWindows) {
                Text(verbatim: "Center New Floating Windows")
            }
            .id("Center New Floating Windows")
            .settingsField(.centerFloatingWindowNewWindows)
            SettingsCaption(
                "On: every new floating window opens centered in its workspace's area, at its own size. Off: a new floating window stays where its app opens it when that's inside the area, and is centered when it would reach past the area's edge. Scratchpad windows keep their slot either way."
            )
        } header: {
            Text(verbatim: "Floating Windows")
        }
    }
}
