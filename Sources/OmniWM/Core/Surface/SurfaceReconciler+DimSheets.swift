// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

@MainActor
final class DimSheets {
    static let shared = DimSheets()

    private var sheets: [Monitor.ID: DimSheetWindow] = [:]

    func sheet(for monitorId: Monitor.ID) -> DimSheetWindow {
        if let sheet = sheets[monitorId] { return sheet }
        let sheet = DimSheetWindow()
        sheets[monitorId] = sheet
        return sheet
    }

    func hide(except kept: Set<Monitor.ID> = []) {
        for (monitorId, sheet) in sheets where !kept.contains(monitorId) {
            sheet.hide()
        }
    }
}

extension SurfaceReconciler {
    func updateDimSheets() {
        guard let controller, controller.hasStartedServices,
              controller.settings.borders.focusFeedback == .dim,
              !controller.isOverviewOpen(),
              let focused = controller.workspaceManager.nativeManagedFocusToken,
              let workspace = controller.workspaceManager.workspace(for: focused),
              let focusedMonitor = controller.workspaceManager.monitor(for: workspace),
              let target = UInt32(exactly: focused.windowId)
        else {
            DimSheets.shared.hide()
            return
        }
        let dimming = controller.settings.borders.inactiveWindowDimming
        let color: NSColor = dimming.direction == .dark ? .black : .white
        var shown: Set<Monitor.ID> = []
        for monitor in controller.workspaceManager.monitors where dimsDisplay(monitor, controller: controller) {
            DimSheets.shared.sheet(for: monitor.id).show(
                frame: monitor.frame, color: color, alpha: CGFloat(dimming.strength),
                below: monitor.id == focusedMonitor.id ? target : nil
            )
            shown.insert(monitor.id)
        }
        DimSheets.shared.hide(except: shown)
    }

    private func dimsDisplay(_ monitor: Monitor, controller: WMController) -> Bool {
        MonitorSettingsStore.get(for: monitor, in: controller.settings.borders.monitorOverrides)?
            .inactiveWindowDimming ?? true
    }
}
