// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import OmniWMAutomation
import SwiftUI

struct InactiveWindowDimmingSection: View {
    @Bindable var borders: BorderSettings
    let controller: WMController
    @State private var connectedMonitors: [Monitor] = Monitor.current()

    var body: some View {
        Section("Dim Inactive Windows") {
            if borders.focusFeedback == .dim {
                strengthRow(
                    "Strength in Dark Mode", field: .bordersInactiveWindowDimmingDarkModeStrength,
                    value: borders.inactiveWindowDimming.darkModeStrength,
                    set: { .setDarkModeStrength($0) }, reset: InactiveWindowDimming.default.darkModeStrength
                )
                strengthRow(
                    "Strength in Light Mode", field: .bordersInactiveWindowDimmingLightModeStrength,
                    value: borders.inactiveWindowDimming.lightModeStrength,
                    set: { .setLightModeStrength($0) }, reset: InactiveWindowDimming.default.lightModeStrength
                )
                SettingsCaption(
                    "Darkens every window except the focused one. A display without the focused window "
                        + "is darkened whole. macOS Dark and Light mode each use their own strength."
                )
                displayToggles
            } else {
                SettingsCaption("Choose Dim under Focus Feedback to dim inactive windows.")
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
        ) { _ in
            connectedMonitors = Monitor.current()
        }
    }

    @ViewBuilder
    private var displayToggles: some View {
        let choices = MonitorOverrideTarget.choices(monitors: connectedMonitors, layers: [borders.monitorOverrides])
        let labels = MonitorSettingsTabModel.displayLabels(for: connectedMonitors)
        ForEach(choices) { display in
            let row = display.settings(in: borders.monitorOverrides)?.id.uuidString
            Toggle(
                MonitorOverridePicker.label(for: display, in: choices, labels: labels),
                isOn: dimsBinding(display)
            )
            .settingsField(.monitorBorderOverrides, row: row, leaf: "inactiveWindowDimming")
        }
        SettingsCaption("Turn off a display to keep its windows at full brightness.")
    }

    private func strengthRow(
        _ label: String,
        field: SettingsFieldID,
        value: Double,
        set command: @escaping (Double) -> IPCInactiveDimmingCommand,
        reset: Double
    ) -> some View {
        SettingsSliderRow(
            field: .init(field),
            label: label,
            value: Binding(get: { value }, set: { _ = controller.performInactiveDimming(command($0)) }),
            range: InactiveWindowDimming.strengthRange,
            step: 0.01,
            valueText: value.formatted(.percent.precision(.fractionLength(0))),
            resetAction: { _ = controller.performInactiveDimming(command(reset)) }
        )
        .id(label)
    }

    private func dimsBinding(_ display: MonitorOverrideTarget) -> Binding<Bool> {
        Binding(
            get: { borders.dimsInactiveWindows(on: display) },
            set: { dims in
                borders.setDimsInactiveWindows(dims, on: display)
                controller.borderSettingsChanged()
            }
        )
    }
}
