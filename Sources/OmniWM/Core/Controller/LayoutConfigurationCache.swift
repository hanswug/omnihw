// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

enum WorkspaceAreaSource: Equatable {
    case display
    case outerGaps(ResolvedGapSettings)
}

struct MonitorLayoutCacheEntry {
    struct Key: Equatable {
        let monitor: Monitor
        let scale: CGFloat
        let revision: UInt64
        let source: WorkspaceAreaSource
    }

    let key: Key
    let monitorRevision: UInt64
    let value: MonitorLayoutFrames
}

struct WorkspacePaddingIndex {
    var revision: UInt64 = .max
    var inUse = false
    var presets: [String: WorkspacePaddingPreset] = [:]
    var changedNames: Set<String> = []
}

struct FocusAreaConfiguration {
    let revision: UInt64
    let runtimeGap: Double
    let source: WorkspaceAreaSource
}

struct InnerGapCacheEntry {
    struct Key: Equatable {
        let monitor: Monitor
        let scale: CGFloat
        let revision: UInt64
        let runtimeGap: Double
    }

    let key: Key
    let monitorRevision: UInt64
    let value: CGFloat
}

struct BorderConfigCacheEntry {
    let revision: UInt64
    let isDark: Bool
    let keyboardMode: KeyboardModeKind
    let value: BorderConfig
}

extension WMController {
    func resolvedBorderConfig() -> BorderConfig {
        let revision = settings.layoutConfigurationRevision
        if let cachedBorderConfig,
           cachedBorderConfig.revision == revision,
           cachedBorderConfig.isDark == borderUsesDarkAppearance,
           cachedBorderConfig.keyboardMode == keyboardModeKind
        {
            return cachedBorderConfig.value
        }
        let value = BorderConfig.from(settings: settings, isDark: borderUsesDarkAppearance)
            .indicating(keyboardModeKind)
        cachedBorderConfig = BorderConfigCacheEntry(
            revision: revision, isDark: borderUsesDarkAppearance, keyboardMode: keyboardModeKind, value: value
        )
        return value
    }
}
