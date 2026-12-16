// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

@MainActor
final class DimSheets {
    static let shared = DimSheets()

    private var sheets: [Monitor.ID: DimSheetWindow] = [:]
    var raisedTarget: UInt32?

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
        if kept.isEmpty { raisedTarget = nil }
    }

    var sheetIds: Set<UInt32> {
        Set(sheets.values.compactMap { UInt32(exactly: $0.windowNumber) })
    }

    static func stack(on frame: CGRect) -> [UInt32] {
        guard let list = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID
        ) as? [[String: Any]] else { return [] }
        return list.compactMap { info in
            guard info[kCGWindowLayer as String] as? Int == 0,
                  let id = info[kCGWindowNumber as String] as? UInt32,
                  let bounds = info[kCGWindowBounds as String] as? [String: CGFloat],
                  let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary),
                  ScreenCoordinateSpace.toAppKit(rect: rect).intersects(frame)
            else { return nil }
            return id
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
            let sheet = DimSheets.shared.sheet(for: monitor.id)
            if monitor.id == focusedMonitor.id {
                placeSheet(sheet, below: target, on: monitor, dimming: dimming, controller: controller)
            } else {
                sheet.show(frame: monitor.frame, color: color, alpha: CGFloat(dimming.strength), below: nil)
            }
            shown.insert(monitor.id)
        }
        DimSheets.shared.hide(except: shown)
    }

    private func placeSheet(
        _ sheet: DimSheetWindow,
        below target: UInt32,
        on monitor: Monitor,
        dimming: InactiveWindowDimming,
        controller: WMController
    ) {
        let color: NSColor = dimming.direction == .dark ? .black : .white
        let stack = DimSheets.stack(on: monitor.frame)
            .filter { !DimSheets.shared.sheetIds.contains($0) || $0 == UInt32(sheet.windowNumber) }
        let others = stack.filter { $0 != UInt32(sheet.windowNumber) }
        if others.first != target, DimSheets.shared.raisedTarget != target {
            DimSheets.shared.raisedTarget = target
            if let token = controller.workspaceManager.nativeManagedFocusToken,
               let axRef = controller.workspaceManager.entry(for: token)?.axRef
            {
                controller.windowFocusOperations.raiseWindow(axRef.element)
            }
        }
        if let index = stack.firstIndex(of: target), index + 1 < stack.count,
           stack[index + 1] == UInt32(sheet.windowNumber), sheet.isVisible,
           sheet.alphaValue == CGFloat(dimming.strength), sheet.backgroundColor == color
        {
            return
        }
        sheet.show(frame: monitor.frame, color: color, alpha: CGFloat(dimming.strength), below: target)
    }

    private func dimsDisplay(_ monitor: Monitor, controller: WMController) -> Bool {
        MonitorSettingsStore.get(for: monitor, in: controller.settings.borders.monitorOverrides)?
            .inactiveWindowDimming ?? true
    }

    func noteDimStackChanged() {
        guard let controller, controller.settings.borders.focusFeedback == .dim else { return }
        noteBorderChanged()
    }
}
