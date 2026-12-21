// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension NiriLayoutEngine {
    func resolvedContainerResetPrimarySpan(
        in workspaceId: WorkspaceDescriptor.ID
    ) -> (proportion: CGFloat, presetWidthIdx: Int?) {
        resolvedContainerResetPrimarySpan(
            settings: monitorContaining(workspace: workspaceId) == nil
                ? globalResolvedSettings() : effectiveSettings(in: workspaceId)
        )
    }

    func resolvedContainerResetPrimarySpan(
        for monitorId: Monitor.ID?
    ) -> (proportion: CGFloat, presetWidthIdx: Int?) {
        resolvedContainerResetPrimarySpan(settings: monitorId.map(effectiveSettings(for:)) ?? globalResolvedSettings())
    }

    private func resolvedContainerResetPrimarySpan(
        settings: ResolvedNiriSettings
    ) -> (proportion: CGFloat, presetWidthIdx: Int?) {
        if settings.defaultContainerPrimarySpan == nil, !settings.fitsVisibleContainerCount,
           case let .proportion(span)? = presetContainerPrimarySpans.first?.kind
        {
            return (span, 0)
        }
        return configuredContainerResetPrimarySpan(settings)
    }

    func configuredContainerResetPrimarySpan(
        in workspaceId: WorkspaceDescriptor.ID
    ) -> (proportion: CGFloat, presetWidthIdx: Int?) {
        configuredContainerResetPrimarySpan(effectiveSettings(in: workspaceId))
    }

    private func configuredContainerResetPrimarySpan(
        _ settings: ResolvedNiriSettings
    ) -> (proportion: CGFloat, presetWidthIdx: Int?) {
        guard !usesAutomaticContainerSpan(settings), let defaultSpan = settings.defaultContainerPrimarySpan else {
            return (1.0 / CGFloat(settings.visibleContainerCount), nil)
        }
        let span = CGFloat(defaultSpan)
        return (span, matchingPresetIndex(for: span))
    }
}
