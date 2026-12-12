// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension WMController {
    func areaSource(for workspaceId: WorkspaceDescriptor.ID?) -> WorkspaceAreaSource {
        guard let workspaceId, !workspaceAreaSources.isEmpty else { return .display }
        return workspaceAreaSources[workspaceId] ?? .display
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
        area(on: monitor, source: areaSource(for: workspaceId))
    }

    func area(shownOn monitor: Monitor) -> WorkspaceArea {
        area(on: monitor, source: areaSource(for: workspaceManager.activeWorkspace(on: monitor.id)?.id))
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
