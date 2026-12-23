// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

extension SettingsStore {
    func toExport() -> SettingsExport {
        var export = SettingsExport(
            hotkeysEnabled: hotkeysEnabled,
            focus: focus.export(),
            mouseWarp: pointer.export(),
            routing: monitors.export(),
            monitorRanking: monitors.ranking,
            gaps: gaps.export(),
            niri: niri.export(),
            workspaceConfigurations: workspaces.configurations,
            defaultLayoutType: workspaces.defaultLayoutType,
            borders: borders.export(),
            overview: overview.export(),
            keyboardModes: keyboardModes.export(),
            hotkeyBindings: hotkeyBindings,
            systemHyperTrigger: systemHyperTrigger,
            hyperKeyModifiers: hyperKeyModifiers,
            workspaceBar: workspaceBar.export(),
            island: island.export(),
            scratchpads: scratchpadsExport(),
            monitorBarSettings: workspaceBar.monitorOverrides,
            appRules: appRules,
            monitorOrientationSettings: monitors.orientationOverrides,
            monitorNiriSettings: niri.monitorOverrides,
            dwindle: dwindle.export(),
            monitorDwindleSettings: dwindle.monitorOverrides,
            monitorGapSettings: gaps.monitorOverrides.filter(\.hasOverrides),
            monitorBorderSettings: borders.monitorOverrides,
            workspacePaddingPresets: gaps.paddingPresets,
            ipcEnabled: ipcEnabled,
            gestures: gestures.export(),
            statusBar: statusBar.export(),
            statusMenu: statusMenu.export(),
            hiddenBar: hiddenBar.export(),
            animationsEnabled: animationsEnabled,
            animationSpeed: animationSpeed,
            slideWorkspaceSwitches: slideWorkspaceSwitches,
            hud: hud,
            showSecureInputExplanation: showSecureInputExplanation,
            commandPalette: commandPalette.export(),
            quakeTerminal: quakeTerminal.export(),
            shellPermissions: shellPermissions.export()
        )
        workspaces.exportBehavior(into: &export)
        exportAppearance(into: &export)
        export.centerFloatingWindow = centerFloatingWindow
        return export
    }

    private func exportAppearance(into export: inout SettingsExport) {
        export.tabRailAppIcons = tabRailAppIcons
        export.tabRailMode = tabRailMode
        export.tabRailPosition = tabRailPosition
    }

    func applyServiceSettings(_ export: SettingsExport) {
        ipcEnabled = export.ipcEnabled
        gestures.apply(export.gestures)
        statusBar.apply(export.statusBar)
        statusMenu.apply(export.statusMenu)
        hiddenBar.apply(export.hiddenBar)
        animationsEnabled = export.animationsEnabled
        animationSpeed = export.animationSpeed
        slideWorkspaceSwitches = export.slideWorkspaceSwitches
        hud = export.hud
        showSecureInputExplanation = export.showSecureInputExplanation
        commandPalette.apply(export.commandPalette)

        quakeTerminal.apply(export.quakeTerminal, baseline: SettingsStore.defaultExport.quakeTerminal)

        tabRailAppIcons = export.tabRailAppIcons
        tabRailMode = export.tabRailMode
        tabRailPosition = export.tabRailPosition
        shellPermissions.apply(export.shellPermissions)
    }
}
