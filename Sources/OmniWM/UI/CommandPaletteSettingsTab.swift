// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct CommandPaletteSettingsTab: View {
    @Bindable var settings: SettingsStore

    var body: some View {
        Form {
            Section("Opening") {
                Toggle("Show Results on Open", isOn: Bindable(settings.commandPalette).openExpanded)
                    .settingsField(.commandPaletteOpenExpanded)
                SettingsCaption(
                    "The palette opens with its results showing, so you can pick one with the arrow keys without typing first."
                )
            }
        }
        .formStyle(.grouped)
    }
}
