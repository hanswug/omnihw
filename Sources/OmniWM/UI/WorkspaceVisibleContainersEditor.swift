// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct WorkspaceVisibleContainersEditor: View {
    @Binding var entries: [WorkspaceVisibleContainerCount]?
    let connectedMonitors: [Monitor]
    let displayDefaults: [Monitor.ID: Int]
    let row: String?

    var body: some View {
        Section {
            rows
        } header: {
            Text(verbatim: "Visible Containers")
                .font(.headline)
                .padding(.top, 12)
        }
    }

    @ViewBuilder private var rows: some View {
        ForEach(connectedMonitors, id: \.id) { monitor in
            Picker(selection: count(on: monitor)) {
                Text(verbatim: "Display Default (\(displayDefaults[monitor.id] ?? 0))").tag(Int?.none)
                ForEach(Array(WorkspaceVisibleContainers.counts), id: \.self) { count in
                    Text(verbatim: "\(count)").tag(Int?.some(count))
                }
            } label: {
                Text(verbatim: monitor.name)
            }
            .settingsField(.workspaces, row: row, leaf: "visibleContainers")
            .id("Visible Containers on \(monitor.name)")
        }

        ForEach(rememberedEntries) { entry in
            LabeledContent {
                HStack {
                    Text(verbatim: "\(entry.count)")
                    Button {
                        entries = WorkspaceVisibleContainers.removing(entry, from: entries)
                    } label: {
                        Text(verbatim: "Forget")
                    }
                    .settingsField(.workspaces, row: row, leaf: "visibleContainers")
                }
            } label: {
                Text(verbatim: "\(entry.monitorName) (not connected)")
            }
        }

        SettingsCaption(
            "Display Default uses the display's Visible Containers, then the global one. The Set Visible Containers hotkeys change this for the workspace in view, on its display."
        )
    }

    private var rememberedEntries: [WorkspaceVisibleContainerCount] {
        let connected = Set(connectedMonitors.compactMap { monitor in
            entries.flatMap { MonitorSettingsStore.get(for: monitor, in: $0) }?.id
        })
        return (entries ?? []).filter { !connected.contains($0.id) }
    }

    private func count(on monitor: Monitor) -> Binding<Int?> {
        Binding(
            get: { entries.flatMap { MonitorSettingsStore.get(for: monitor, in: $0) }?.count },
            set: { count in
                if let count {
                    entries = WorkspaceVisibleContainers.setting(count, on: monitor, in: entries)
                } else if let entry = entries.flatMap({ MonitorSettingsStore.get(for: monitor, in: $0) }) {
                    entries = WorkspaceVisibleContainers.removing(entry, from: entries)
                }
            }
        )
    }
}
