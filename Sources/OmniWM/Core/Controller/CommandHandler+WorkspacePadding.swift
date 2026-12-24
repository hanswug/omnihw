// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension CommandHandler {
    func performPaddingAction(_ action: WorkspacePaddingAction, on monitorId: Monitor.ID?) -> ExternalCommandResult {
        changeWorkspacePadding(on: monitorId) { current, names in
            switch action {
            case .cycle: Self.nextPadding(after: current, in: names)
            case .set(position: 0): nil
            case let .set(position): names.indices.contains(position - 1) ? names[position - 1] : current
            }
        }
    }

    private func changeWorkspacePadding(
        on monitorId: Monitor.ID?,
        _ change: (_ current: String?, _ names: [String]) -> String?
    ) -> ExternalCommandResult {
        guard let controller,
              let workspace = activeWorkspaceForCommand(controller: controller, on: monitorId),
              let monitor = controller.workspaceManager.monitor(for: workspace.id),
              let configuration = controller.settings.workspaces.configurations.first(where: {
                  $0.name == workspace.name
              })
        else { return .noChange }
        let names = controller.paddingNames(on: monitor)
        guard !names.isEmpty else { return .noChange }
        return setWorkspacePadding(change(configuration.padding, names), forWorkspaceNamed: workspace.name)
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
        controller.updatePaddingPresets()
        if let ipcApplicationBridge = controller.ipcApplicationBridge {
            Task {
                await ipcApplicationBridge.publishEvent(.layoutChanged)
            }
        }
        return .executed
    }
}
