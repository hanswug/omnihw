// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension CommandHandler {
    func cycleWorkspacePadding(on monitorId: Monitor.ID? = nil) -> ExternalCommandResult {
        guard let controller,
              let workspace = activeWorkspaceForCommand(controller: controller, on: monitorId),
              let monitor = controller.workspaceManager.monitor(for: workspace.id),
              let configuration = controller.settings.workspaces.configurations.first(where: {
                  $0.name == workspace.name
              })
        else { return .noChange }
        let names = controller.settings.gaps.paddingPresets
            .filter { $0.values(for: monitor) != nil }
            .map(\.name)
        guard !names.isEmpty else { return .noChange }
        return setWorkspacePadding(
            Self.nextPadding(after: configuration.padding, in: names),
            forWorkspaceNamed: workspace.name
        )
    }

    static func nextPadding(after current: String?, in names: [String]) -> String? {
        let cycle: [String?] = [nil] + names
        let index = cycle.firstIndex(of: current) ?? 0
        return cycle[(index + 1) % cycle.count]
    }

    @discardableResult
    func setWorkspacePadding(_ padding: String?, forWorkspaceNamed workspaceName: String) -> ExternalCommandResult {
        guard let controller else { return .noChange }
        var configs = controller.settings.workspaces.configurations
        guard let index = configs.firstIndex(where: { $0.name == workspaceName }),
              configs[index].padding != padding
        else { return .noChange }
        guard controller.settings.permitsWorkspacePaddingEdit(for: configs[index].id)
        else { return .workspaceStateConflict }
        configs[index] = configs[index].with(padding: padding)
        controller.settings.workspaces.configurations = configs
        guard controller.settings.workspaces.configurations == configs else { return .noChange }
        controller.refreshStatusBar()
        controller.layoutRefreshController.requestRelayout(reason: .workspacePaddingChanged)
        if let ipcApplicationBridge = controller.ipcApplicationBridge {
            Task {
                await ipcApplicationBridge.publishEvent(.layoutChanged)
            }
        }
        return .executed
    }
}
