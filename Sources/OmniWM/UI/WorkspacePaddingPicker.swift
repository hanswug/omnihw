// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct WorkspacePaddingPicker: View {
    @Binding var selection: String?
    let presetNames: [String]
    let row: String?

    var body: some View {
        Picker(selection: $selection) {
            Text(verbatim: "None").tag(String?.none)
            ForEach(choices, id: \.self) { name in
                Text(verbatim: name).tag(String?.some(name))
            }
        } label: {
            Text(verbatim: "Padding Preset")
        }
        .settingsField(.workspaces, row: row, leaf: "padding")
        .id("Padding Preset")

        SettingsCaption(
            "Presets are set per display on the Spacing page. Cycle Workspace Padding also changes this for the workspace in view."
        )
    }

    private var choices: [String] {
        guard let selection, !presetNames.contains(selection) else { return presetNames }
        return presetNames + [selection]
    }
}

struct WorkspacePaddingTag: View {
    let padding: String?

    var body: some View {
        if let padding {
            Text(verbatim: padding)
                .font(.caption)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(4)
                .help(Text(verbatim: "Padding preset"))
        }
    }
}
