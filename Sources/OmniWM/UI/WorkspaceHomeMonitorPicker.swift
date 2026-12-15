// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct WorkspaceHomeMonitorPicker: View {
    @Binding var selection: MonitorAssignment
    let connectedMonitors: [Monitor]

    var body: some View {
        let home = WorkspaceHomeSelection(selection, monitors: connectedMonitors)
        let labels = MonitorSettingsTabModel.displayLabels(for: connectedMonitors)
        Picker("Home Monitor", selection: $selection) {
            Text("Main").tag(MonitorAssignment.main)
            Text("Secondary").tag(MonitorAssignment.secondary)
            Text("Tertiary").tag(MonitorAssignment.tertiary)
            Divider()
            if case .specificDisplay = selection, home.monitor == nil {
                Text(home.displayName(labels: labels))
                    .tag(selection)
                Divider()
            }
            ForEach(connectedMonitors, id: \.id) { monitor in
                HStack {
                    Text(labels[monitor.id]?.numberedName ?? monitor.name)
                    if monitor.isMain {
                        Text("(Main)")
                            .foregroundStyle(.secondary)
                    }
                    if monitor.displayUUID == nil {
                        Text("(Session only)")
                            .foregroundStyle(.secondary)
                    }
                }
                .tag(home.tag(for: monitor))
            }
        }
        .id("Home Monitor")
    }
}
