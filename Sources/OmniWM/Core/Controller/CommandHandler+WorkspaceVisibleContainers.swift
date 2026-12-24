// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension CommandHandler {
    func setWorkspaceVisibleContainers(_ count: Int, on monitorId: Monitor.ID? = nil) -> ExternalCommandResult {
        guard let controller,
              WorkspaceVisibleContainers.counts.contains(count),
              let workspace = activeWorkspaceForCommand(controller: controller, on: monitorId),
              let monitor = controller.workspaceManager.monitor(for: workspace.id),
              controller.settings.workspaces.layoutType(for: workspace.name) != .dwindle
        else { return .noChange }
        var configs = controller.settings.workspaces.configurations
        guard let index = configs.firstIndex(where: { $0.name == workspace.name }) else { return .noChange }
        let entries = configs[index].visibleContainers
        guard entries.flatMap({ MonitorSettingsStore.get(for: monitor, in: $0) })?.count != count else {
            return .noChange
        }
        guard controller.settings.permitsWorkspaceEdit(for: configs[index].id, leaf: "visibleContainers")
        else { return .workspaceStateConflict }
        configs[index] = configs[index].with(
            visibleContainers: WorkspaceVisibleContainers.setting(count, on: monitor, in: entries)
        )
        controller.settings.workspaces.configurations = configs
        guard controller.settings.workspaces.configurations == configs else { return .noChange }
        controller.applyWorkspaceVisibleContainers(to: workspace.id)
        if let ipcApplicationBridge = controller.ipcApplicationBridge {
            Task {
                await ipcApplicationBridge.publishEvent(.layoutChanged)
            }
        }
        return .executed
    }
}
