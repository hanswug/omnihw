// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension WMController {
    func applyWorkspaceVisibleContainers(to workspaceId: WorkspaceDescriptor.ID? = nil) {
        guard niriEngine != nil else { return }
        niriLayoutHandler.refreshResolvedMonitorSettings()
        if let workspaceId {
            layoutRefreshController.requestRelayout(reason: .layoutConfigChanged, affectedWorkspaceIds: [workspaceId])
        } else {
            layoutRefreshController.requestRelayout(reason: .layoutConfigChanged)
        }
        noteVisibleContainersChanged()
    }

    func visibleContainerCount(shownOn monitor: Monitor) -> Int {
        let displayDefault = settings.niri.visibleContainerCountUntracked(for: monitor)
        guard let workspaceId = workspaceManager.visibleWorkspaceId(on: monitor.id),
              let name = workspaceManager.descriptor(for: workspaceId)?.name
        else { return displayDefault }
        return ownVisibleContainerCount(forWorkspaceNamed: name, on: monitor) ?? displayDefault
    }

    func visibleContainerCount(forWorkspaceNamed name: String, on monitor: Monitor) -> Int {
        ownVisibleContainerCount(forWorkspaceNamed: name, on: monitor)
            ?? settings.niri.visibleContainerCountUntracked(for: monitor)
    }

    var hasWorkspaceVisibleContainers: Bool {
        refreshVisibleContainersIndex()
        return !workspaceVisibleContainersIndex.entries.isEmpty
    }

    func ownVisibleContainerCount(forWorkspaceNamed name: String, on monitor: Monitor) -> Int? {
        refreshVisibleContainersIndex()
        guard let entries = workspaceVisibleContainersIndex.entries[name] else { return nil }
        return WorkspaceVisibleContainers.ownCount(in: entries, on: monitor)
    }

    private func refreshVisibleContainersIndex() {
        let revision = settings.layoutConfigurationRevision
        guard workspaceVisibleContainersIndex.revision != revision else { return }
        var entries: [String: [WorkspaceVisibleContainerCount]] = [:]
        var newWindows: [String: [WorkspaceNewWindows]] = [:]
        for workspace in settings.workspaces.configurationsUntracked {
            if let own = workspace.visibleContainers { entries[workspace.name] = own }
            if let own = workspace.newWindows { newWindows[workspace.name] = own }
        }
        workspaceVisibleContainersIndex = WorkspaceVisibleContainersIndex(
            revision: revision,
            entries: entries,
            newWindows: newWindows
        )
    }

    func applyNewWindowRules() {
        guard niriEngine != nil else { return }
        niriLayoutHandler.refreshResolvedMonitorSettings()
        surfaceReconciler.noteBordersAndBarsChanged()
    }

    var hasNewWindowRules: Bool {
        refreshVisibleContainersIndex()
        return !workspaceVisibleContainersIndex.newWindows.isEmpty
    }

    func newWindowRule(forWorkspaceNamed name: String, on monitor: Monitor) -> NewWindowRule {
        refreshVisibleContainersIndex()
        return WorkspaceNewWindows.rule(in: workspaceVisibleContainersIndex.newWindows[name], on: monitor) ?? .standard
    }

    func newWindowRule(shownOn monitor: Monitor) -> NewWindowRule? {
        guard let workspaceId = workspaceManager.visibleWorkspaceId(on: monitor.id),
              workspaceManager.activeLayoutKind(for: workspaceId) == .niri,
              let name = workspaceManager.descriptor(for: workspaceId)?.name
        else { return nil }
        return newWindowRule(forWorkspaceNamed: name, on: monitor)
    }
}
