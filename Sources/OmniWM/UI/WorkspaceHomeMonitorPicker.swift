// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct WorkspaceHomeMonitorPicker: View {
    @Binding var selection: MonitorAssignment
    let connectedMonitors: [Monitor]

    var body: some View {
        Picker("Home Monitor", selection: $selection) {
            Text("Main").tag(MonitorAssignment.main)
            Text("Secondary").tag(MonitorAssignment.secondary)
            Text("Tertiary").tag(MonitorAssignment.tertiary)
            Divider()
            if case let .specificDisplay(output) = selection,
               output.resolveMonitor(in: connectedMonitors) == nil
            {
                Text("Unavailable: \(output.name)")
                    .tag(selection)
                Divider()
            }
            ForEach(connectedMonitors, id: \.id) { monitor in
                HStack {
                    Text(monitor.name)
                    if monitor.isMain {
                        Text("(Main)")
                            .foregroundStyle(.secondary)
                    }
                    if monitor.displayUUID == nil {
                        Text("(Session only)")
                            .foregroundStyle(.secondary)
                    }
                }
                .tag(MonitorAssignment.specificDisplay(OutputId(from: monitor)))
            }
        }
        .id("Home Monitor")
    }
}
