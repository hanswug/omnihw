// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
import OmniWMAutomation

extension CommandHandler {
    func performNewWindowAction(_ action: NewWindowAction, on monitorId: Monitor.ID?) -> ExternalCommandResult {
        switch action {
        case .cyclePlace: cycleNewWindowPlace(on: monitorId)
        case let .setPlace(place): setNewWindowPlace(place, on: monitorId)
        case .cycleJoin: cycleNewWindowJoin(on: monitorId)
        case let .setJoin(join): setNewWindowJoin(join, on: monitorId)
        case .toggleJoinWhenFull: toggleJoinWhenVCFull(on: monitorId)
        }
    }

    private func cycleNewWindowPlace(on monitorId: Monitor.ID?) -> ExternalCommandResult {
        changeNewWindowRule(on: monitorId) { rule, _ in rule.with(place: rule.place.next) } message: {
            .newWindowPlace($0.place)
        }
    }

    private func setNewWindowPlace(_ place: IPCNewWindowPlace, on monitorId: Monitor.ID?) -> ExternalCommandResult {
        changeNewWindowRule(on: monitorId) { rule, _ in rule.with(place: place) } message: {
            .newWindowPlace($0.place)
        }
    }

    private func cycleNewWindowJoin(on monitorId: Monitor.ID?) -> ExternalCommandResult {
        changeNewWindowRule(on: monitorId) { rule, _ in rule.with(join: rule.nextJoin) } message: {
            .newWindowJoin($0.effectiveJoin)
        }
    }

    private func setNewWindowJoin(_ join: IPCNewWindowJoin, on monitorId: Monitor.ID?) -> ExternalCommandResult {
        changeNewWindowRule(on: monitorId) { rule, _ in rule.with(join: join) } message: {
            .newWindowJoin($0.effectiveJoin)
        }
    }

    private func toggleJoinWhenVCFull(on monitorId: Monitor.ID?) -> ExternalCommandResult {
        changeNewWindowRule(on: monitorId) { rule, workspaceId in
            rule.watching(!rule.joinsWhenFull, startingWith: joinMatchingColumn(in: workspaceId))
        } message: {
            .joinWhenVCFull($0.joinsWhenFull ? $0.effectiveJoin : nil)
        }
    }

    private func joinMatchingColumn(in workspaceId: WorkspaceDescriptor.ID) -> IPCNewWindowJoin {
        guard let controller, let engine = controller.niriEngine else { return .tabbed }
        return engine.newWindowJoinMatchingColumn(
            in: workspaceId,
            selectedNodeId: controller.workspaceManager.niriViewportState(for: workspaceId).selectedNodeId
        )
    }

    private func changeNewWindowRule(
        on monitorId: Monitor.ID?,
        _ change: (NewWindowRule, WorkspaceDescriptor.ID) -> NewWindowRule,
        message: (NewWindowRule) -> HUDMessage
    ) -> ExternalCommandResult {
        guard let controller,
              let workspace = activeWorkspaceForCommand(controller: controller, on: monitorId),
              let monitor = controller.workspaceManager.monitor(for: workspace.id),
              controller.settings.workspaces.layoutType(for: workspace.name) != .dwindle
        else { return .noChange }
        var configs = controller.settings.workspaces.configurations
        guard let index = configs.firstIndex(where: { $0.name == workspace.name }) else { return .noChange }
        let entries = configs[index].newWindows
        let rule = WorkspaceNewWindows.rule(in: entries, on: monitor) ?? .standard
        let changed = change(rule, workspace.id)
        guard changed != rule else { return .noChange }
        guard controller.settings.permitsWorkspaceEdit(for: configs[index].id, leaf: "newWindows")
        else { return .workspaceStateConflict }
        configs[index] = configs[index].with(
            newWindows: WorkspaceNewWindows.setting(changed, on: monitor, in: entries)
        )
        controller.settings.workspaces.configurations = configs
        guard controller.settings.workspaces.configurations == configs else { return .noChange }
        controller.applyNewWindowRules()
        controller.showHUD(message(changed), in: workspace.id)
        return .executed
    }
}
