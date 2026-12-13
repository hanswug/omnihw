// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import OmniWMAutomation
import SwiftUI

struct FocusFeedbackSection: View {
    @Bindable var borders: BorderSettings
    let controller: WMController

    var body: some View {
        Section {
            Picker(selection: modeBinding) {
                ForEach(IPCFocusFeedbackMode.allCases, id: \.self) { mode in
                    Text(verbatim: mode.displayName).tag(mode)
                }
            } label: {
                Text(verbatim: "Show Focus With")
            }
            .pickerStyle(.segmented)
            .id("Show Focus With")
            .settingsField(.bordersFocusFeedback)
            SettingsCaption(
                "Border outlines the focused window; Dim darkens or lightens every other window. "
                    + "Cycle Focus Feedback switches between them from a hotkey."
            )
        } header: {
            Text(verbatim: "Focus Feedback")
        }
    }

    private var modeBinding: Binding<IPCFocusFeedbackMode> {
        Binding(
            get: { borders.focusFeedback },
            set: {
                borders.focusFeedback = $0
                controller.borderSettingsChanged()
            }
        )
    }
}
