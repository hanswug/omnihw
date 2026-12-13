// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct SpacingPaddingPresetsSection: View {
    @Bindable var settings: SettingsStore
    @Bindable var controller: WMController
    let target: MonitorOverrideTarget?

    var body: some View {
        Section {
            ForEach(Array(settings.gaps.paddingPresets.enumerated()), id: \.offset) { index, preset in
                nameRow(index: index, preset: preset)
                if let target {
                    displayRows(index: index, preset: preset, target: target)
                }
            }
            Button {
                edit(keeping: rows + [nil]) { presets, _ in
                    presets.append(WorkspacePaddingPreset(name: WorkspacePaddingPresetEdits.nextName(in: presets)))
                }
            } label: {
                Text(verbatim: "Add Preset")
            }
            .id("Add Padding Preset")
            SettingsCaption(
                target == nil
                    ? "Select a display above to turn presets on for it and set their margins."
                    :
                    "Margins are measured from the display's edges, like the outer margins. A preset that is off for a display leaves its workspaces on that display's own margins."
            )
            SettingsCaption(
                "Pick a workspace's preset in Settings > Workspaces, or cycle the workspace in view with Cycle Workspace Padding."
            )
        } header: {
            Text(verbatim: "Padding Presets")
        }
        .id("Padding Presets")
    }

    private var rows: [Int?] {
        settings.gaps.paddingPresets.indices.map(Optional.some)
    }

    private func nameRow(index: Int, preset: WorkspacePaddingPreset) -> some View {
        HStack {
            PaddingPresetNameField(name: preset.name) { newName in
                edit(keeping: rows) { presets, workspaces in
                    WorkspacePaddingPresetEdits.rename(
                        preset.name, to: newName, presets: &presets, workspaces: &workspaces
                    )
                }
            }
            .settingsField(.workspacePaddingPresets, index: index, leaf: "name")
            Button(role: .destructive) {
                edit(keeping: rows.filter { $0 != index }) { presets, workspaces in
                    WorkspacePaddingPresetEdits.remove(at: index, presets: &presets, workspaces: &workspaces)
                }
            } label: {
                Label {
                    Text(verbatim: "Remove \(preset.name)")
                } icon: {
                    Image(systemName: "minus.circle")
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
            .help(Text(verbatim: "Remove \(preset.name); workspaces using it go back to none"))
        }
    }

    @ViewBuilder
    private func displayRows(
        index: Int,
        preset: WorkspacePaddingPreset,
        target: MonitorOverrideTarget
    ) -> some View {
        let values = target.settings(in: preset.displays)
        Toggle(isOn: Binding(
            get: { values != nil },
            set: { isOn in
                store(
                    isOn ? WorkspacePaddingDisplayValues(monitorName: target.name) : nil,
                    index: index,
                    target: target
                )
            }
        )) {
            Text(verbatim: "On for \(target.name)")
        }
        if let values {
            HStack(alignment: .top, spacing: 16) {
                marginField("Left", \.left, values: values, index: index, target: target)
                marginField("Right", \.right, values: values, index: index, target: target)
                marginField("Top", \.top, values: values, index: index, target: target)
                marginField("Bottom", \.bottom, values: values, index: index, target: target)
                Spacer(minLength: 0)
            }
            .settingsField(.workspacePaddingPresets, index: index, leaf: "displays")
        }
    }

    private func marginField(
        _ label: String,
        _ key: WritableKeyPath<WorkspacePaddingDisplayValues, Double>,
        values: WorkspacePaddingDisplayValues,
        index: Int,
        target: MonitorOverrideTarget
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: label)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(value: Binding(
                get: { values[keyPath: key] },
                set: { newValue in
                    var updated = values
                    updated[keyPath: key] = max(0, newValue)
                    store(updated, index: index, target: target)
                }
            ), format: .number.grouping(.never)) {
                Text(verbatim: label)
            }
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .frame(width: 72)
        }
    }

    private func store(_ values: WorkspacePaddingDisplayValues?, index: Int, target: MonitorOverrideTarget) {
        edit(keeping: rows) { presets, _ in
            target.store(values, in: &presets[index].displays)
        }
    }

    private func edit(
        keeping rows: [Int?],
        _ change: (inout [WorkspacePaddingPreset], inout [WorkspaceConfiguration]) -> Void
    ) {
        var presets = settings.gaps.paddingPresets
        var workspaces = settings.workspaces.configurations
        change(&presets, &workspaces)
        if presets != settings.gaps.paddingPresets {
            settings.editList(at: ["workspacePaddingPresets"], keeping: rows) {
                settings.gaps.paddingPresets = presets
            }
        }
        if workspaces != settings.workspaces.configurations {
            settings.workspaces.configurations = workspaces
        }
        controller.updatePaddingPresets()
    }
}

private struct PaddingPresetNameField: View {
    let name: String
    let onCommit: (String) -> Void
    @State private var draft: String

    init(name: String, onCommit: @escaping (String) -> Void) {
        self.name = name
        self.onCommit = onCommit
        _draft = State(initialValue: name)
    }

    var body: some View {
        TextField(text: $draft) {
            Text(verbatim: "Preset Name")
        }
        .labelsHidden()
        .textFieldStyle(.roundedBorder)
        .onSubmit {
            if draft != name { onCommit(draft) }
            draft = name
        }
        .onChange(of: name) { _, newName in draft = newName }
    }
}
