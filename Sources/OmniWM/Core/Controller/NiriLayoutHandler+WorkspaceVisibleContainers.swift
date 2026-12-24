// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension NiriLayoutHandler {
    func pushWorkspaceVisibleContainerCounts(to engine: NiriLayoutEngine, on monitor: Monitor) {
        guard let controller else { return }
        var counts: [WorkspaceDescriptor.ID: Int] = [:]
        if controller.hasWorkspaceVisibleContainers {
            for workspace in controller.workspaceManager.workspaces {
                if let count = controller.ownVisibleContainerCount(forWorkspaceNamed: workspace.name, on: monitor) {
                    counts[workspace.id] = count
                }
            }
        }
        engine.updateWorkspaceVisibleContainerCounts(counts, for: monitor.id)
        for workspace in controller.workspaceManager.workspaces {
            let rule = controller.newWindowRule(forWorkspaceNamed: workspace.name, on: monitor)
            engine.setNewWindowRule(rule, for: workspace.id, on: monitor.id)
        }
    }

    func syncWorkspaceVisibleContainerCount(
        _ workspace: WorkspaceDescriptor,
        on monitor: Monitor,
        engine: NiriLayoutEngine
    ) {
        guard let controller else { return }
        let count = controller.ownVisibleContainerCount(forWorkspaceNamed: workspace.name, on: monitor)
        engine.setWorkspaceVisibleContainerCount(count, for: workspace.id, on: monitor.id)
        let rule = controller.newWindowRule(forWorkspaceNamed: workspace.name, on: monitor)
        engine.setNewWindowRule(rule, for: workspace.id, on: monitor.id)
    }
}
