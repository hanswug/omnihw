// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import OmniWMAutomation
import SwiftUI

struct WorkspaceNewWindowsEditor: View {
    @Binding var entries: [WorkspaceNewWindows]?
    let connectedMonitors: [Monitor]
    let row: String?

    var body: some View {
        Section {
            rows
        } header: {
            Text(verbatim: "New Windows")
                .font(.headline)
                .padding(.top, 12)
        }
    }

    @ViewBuilder private var rows: some View {
        ForEach(connectedMonitors, id: \.id) { monitor in
            let rule = rule(on: monitor)
            Picker(selection: rule.place) {
                ForEach(IPCNewWindowPlace.allCases, id: \.self) { place in
                    Text(verbatim: place.displayName).tag(place)
                }
            } label: {
                Text(verbatim: "Where on \(monitor.name)")
            }
            .settingsField(.workspaces, row: row, leaf: "newWindows")
            .id("New Windows Where on \(monitor.name)")

            Picker(selection: join(on: monitor)) {
                ForEach(rule.wrappedValue.selectableJoins, id: \.self) { join in
                    Text(verbatim: join.displayName).tag(join)
                }
            } label: {
                Text(verbatim: "How on \(monitor.name)")
            }
            .settingsField(.workspaces, row: row, leaf: "newWindows")
            .id("New Windows How on \(monitor.name)")

            Toggle(isOn: watcher(on: monitor)) {
                Text(verbatim: "Join When VC Full on \(monitor.name)")
            }
            .settingsField(.workspaces, row: row, leaf: "newWindows")
            .id("Join When VC Full on \(monitor.name)")
        }

        ForEach(rememberedEntries) { entry in
            LabeledContent {
                HStack {
                    Text(verbatim: "\(entry.rule.place.displayName), \(entry.rule.effectiveJoin.displayName)")
                    Button {
                        entries = WorkspaceNewWindows.removing(entry, from: entries)
                    } label: {
                        Text(verbatim: "Forget")
                    }
                    .settingsField(.workspaces, row: row, leaf: "newWindows")
                }
            } label: {
                Text(verbatim: "\(entry.monitorName) (not connected)")
            }
        }

        SettingsCaption(
            "Where picks the spot, How the way in. With Join When VC Full, new windows get their own column until the workspace has as many columns as its Visible Containers, then join one."
        )
    }

    private var rememberedEntries: [WorkspaceNewWindows] {
        let connected = Set(connectedMonitors.compactMap { monitor in
            entries.flatMap { MonitorSettingsStore.get(for: monitor, in: $0) }?.id
        })
        return (entries ?? []).filter { !connected.contains($0.id) }
    }

    private func rule(on monitor: Monitor) -> Binding<NewWindowRule> {
        Binding(
            get: { WorkspaceNewWindows.rule(in: entries, on: monitor) ?? .standard },
            set: { entries = WorkspaceNewWindows.setting($0, on: monitor, in: entries) }
        )
    }

    private func join(on monitor: Monitor) -> Binding<IPCNewWindowJoin> {
        let rule = rule(on: monitor)
        return Binding(
            get: { rule.wrappedValue.effectiveJoin },
            set: { rule.wrappedValue = rule.wrappedValue.with(join: $0) }
        )
    }

    private func watcher(on monitor: Monitor) -> Binding<Bool> {
        let rule = rule(on: monitor)
        return Binding(
            get: { rule.wrappedValue.joinsWhenFull },
            set: { rule.wrappedValue = rule.wrappedValue.watching($0, startingWith: .tabbed) }
        )
    }
}
