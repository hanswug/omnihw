// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import OmniWMAutomation

extension IPCFocusFeedbackMode {
    var next: Self {
        let modes = Self.allCases
        let index = modes.firstIndex(of: self) ?? modes.startIndex
        return modes[(index + 1) % modes.count]
    }
}

extension WMController {
    var dimsInactiveWindows: Bool {
        settings.borders.focusFeedback == .dim
    }

    func applySurfaceBorderSettings(bordersEnabled: Bool) {
        let dimmed = dimsInactiveWindows
        surfaceReconciler.applyBorderSettings(settings.borders, bordersEnabled: bordersEnabled)
        if !dimmed, dimsInactiveWindows { axEventHandler.resolveFocusedModalParent() }
    }

    func performInactiveDimming(_ command: IPCInactiveDimmingCommand) -> ExternalCommandResult {
        let borders = settings.borders
        var mode = borders.focusFeedback
        var dimming = borders.inactiveWindowDimming
        switch command {
        case .cycleFocusFeedback: mode = mode.next
        case let .setFocusFeedback(next): mode = next
        case let .setDarkModeStrength(strength): dimming.darkModeStrength = strength
        case let .setLightModeStrength(strength): dimming.lightModeStrength = strength
        }
        let modeChanged = mode != borders.focusFeedback
        guard modeChanged || dimming != borders.inactiveWindowDimming else { return .noChange }
        borders.focusFeedback = mode
        borders.inactiveWindowDimming = dimming
        borderSettingsChanged()
        if modeChanged { showFocusFeedbackToast(mode) }
        return .executed
    }

    private func showFocusFeedbackToast(_ mode: IPCFocusFeedbackMode) {
        guard let workspace = activeWorkspace(),
              let monitor = workspaceManager.monitor(for: workspace.id)
        else { return }
        let focusFrame = workspaceManager.borderFocusToken.flatMap(preferredKeyboardFocusFrame(for:))
        columnModeToast.show(
            .focusFeedback(mode),
            columnFrame: focusFrame ?? monitor.visibleFrame,
            visibleFrame: monitor.visibleFrame,
            motion: motionPolicy.snapshot(),
            source: .init(workspaceId: workspace.id, monitorId: monitor.id)
        )
    }
}
