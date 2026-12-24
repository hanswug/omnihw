// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension WMController {
    func areaSource(for workspaceId: WorkspaceDescriptor.ID?, on monitor: Monitor) -> WorkspaceAreaSource {
        guard let workspaceId,
              let values = paddingPreset(for: workspaceId)?.values(for: monitor)
        else { return .display }
        let display = settings.gaps.resolved(for: monitor)
        return .outerGaps(ResolvedGapSettings(
            innerGap: display.innerGap,
            outerGapLeft: CGFloat(values.left),
            outerGapRight: CGFloat(values.right),
            outerGapTop: CGFloat(values.top),
            outerGapBottom: CGFloat(values.bottom),
            fullscreenUsesOuterGaps: true
        ))
    }

    func areaSource(for workspaceId: WorkspaceDescriptor.ID, onMonitorId monitorId: Monitor.ID) -> WorkspaceAreaSource {
        guard paddingPreset(for: workspaceId) != nil,
              let monitor = workspaceManager.monitor(byId: monitorId)
        else { return .display }
        return areaSource(for: workspaceId, on: monitor)
    }

    func paddingNames(on monitor: Monitor) -> [String] {
        settings.gaps.paddingPresets.filter { $0.values(for: monitor) != nil }.map(\.name)
    }

    func paddingName(for workspaceId: WorkspaceDescriptor.ID, on monitor: Monitor) -> String? {
        guard let preset = paddingPreset(for: workspaceId), preset.values(for: monitor) != nil else { return nil }
        return preset.name
    }

    func updatePaddingPresets() {
        refreshStatusBar()
        layoutRefreshController.requestRelayout(
            reason: .workspacePaddingChanged,
            affectedWorkspaceIds: workspacesToLayOutAfterPaddingChange()
        )
    }

    func workspacesToLayOutAfterPaddingChange() -> Set<WorkspaceDescriptor.ID> {
        refreshPaddingIndex()
        let names = workspacePaddingIndex.changedNames
        guard !names.isEmpty else { return [] }
        workspacePaddingIndex.changedNames = []
        let changed = workspaceManager.workspaces.filter { names.contains($0.name) }.map(\.id)
        return layoutRefreshController.currentActiveWorkspaceIds().union(changed)
    }

    func paddingPreset(for workspaceId: WorkspaceDescriptor.ID) -> WorkspacePaddingPreset? {
        refreshPaddingIndex()
        guard workspacePaddingIndex.inUse,
              let name = workspaceManager.descriptor(for: workspaceId)?.name
        else { return nil }
        return workspacePaddingIndex.presets[name]
    }

    private func refreshPaddingIndex() {
        let revision = settings.layoutConfigurationRevision
        guard workspacePaddingIndex.revision != revision else { return }
        let presets = Self.paddingPresetsByWorkspaceName(
            workspaces: settings.workspaces.configurationsUntracked,
            presets: settings.gaps.paddingPresetsUntracked
        )
        let old = workspacePaddingIndex
        var changed = old.changedNames
        changed.formUnion(old.presets.keys.filter { presets[$0] != old.presets[$0] })
        changed.formUnion(presets.keys.filter { old.presets[$0] == nil })
        workspacePaddingIndex = WorkspacePaddingIndex(
            revision: revision, inUse: !presets.isEmpty, presets: presets, changedNames: changed
        )
    }

    private static func paddingPresetsByWorkspaceName(
        workspaces: [WorkspaceConfiguration],
        presets: [WorkspacePaddingPreset]
    ) -> [String: WorkspacePaddingPreset] {
        guard !presets.isEmpty else { return [:] }
        let byName = Dictionary(presets.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [String: WorkspacePaddingPreset] = [:]
        for workspace in workspaces {
            guard let name = workspace.padding, let preset = byName[name] else { continue }
            result[workspace.name] = preset
        }
        return result
    }

    func outerGaps(for source: WorkspaceAreaSource, on monitor: Monitor) -> ResolvedGapSettings {
        switch source {
        case .display: settings.gaps.resolved(for: monitor)
        case let .outerGaps(gaps): gaps
        }
    }

    func area(for workspaceId: WorkspaceDescriptor.ID) -> WorkspaceArea? {
        guard let monitor = workspaceManager.monitor(for: workspaceId) else { return nil }
        return area(for: workspaceId, on: monitor)
    }

    func area(for workspaceId: WorkspaceDescriptor.ID, on monitor: Monitor) -> WorkspaceArea {
        area(on: monitor, source: areaSource(for: workspaceId, on: monitor))
    }

    func area(shownOn monitor: Monitor) -> WorkspaceArea {
        area(on: monitor, source: areaSource(for: workspaceManager.activeWorkspace(on: monitor.id)?.id, on: monitor))
    }

    private func area(on monitor: Monitor, source: WorkspaceAreaSource) -> WorkspaceArea {
        let scale = backingScaleFactor(for: monitor)
        let frames = layoutFrames(for: monitor, scale: scale, source: source)
        let gap = innerGap(for: monitor, scale: scale)
        return WorkspaceArea(
            monitorId: monitor.id,
            displayId: monitor.displayId,
            frames: frames,
            niriWorkingFrame: niriWorkingFrame(frames.workingFrame, roomGapLimits: frames.roomGapLimits, gap: gap),
            innerGap: gap,
            scale: scale
        )
    }
}
