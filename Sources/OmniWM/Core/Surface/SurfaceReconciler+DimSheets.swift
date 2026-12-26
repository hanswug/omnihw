// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

@MainActor
final class DimSheets {
    static let shared = DimSheets()

    private var sheets: [Monitor.ID: DimSheetWindow] = [:]
    var placedTarget: UInt32?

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
        if kept.isEmpty { placedTarget = nil }
    }

    struct Plan: Equatable {
        var raisesTarget: Bool
        var reordersSheet: Bool
    }

    func placement(stack: [UInt32], target: UInt32, sheet: UInt32) -> Plan {
        let plan = Self.plan(stack: stack, target: target, sheet: sheet, placedTarget: placedTarget)
        placedTarget = target
        return plan
    }

    nonisolated static func plan(stack: [UInt32], target: UInt32, sheet: UInt32, placedTarget: UInt32?) -> Plan {
        let frontmost = stack.first { $0 != sheet }
        let directlyBelow = stack.firstIndex(of: target).map { $0 + 1 < stack.count && stack[$0 + 1] == sheet } ?? false
        return Plan(raisesTarget: frontmost != target && placedTarget != target, reordersSheet: !directlyBelow)
    }

    nonisolated static func isCovered(_ rail: UInt32, by target: UInt32, in stack: [UInt32]) -> Bool {
        guard let railIndex = stack.firstIndex(of: rail), let targetIndex = stack.firstIndex(of: target)
        else { return false }
        return railIndex > targetIndex
    }

    nonisolated static func holdsPlacement(for owner: NativeFocusOwner) -> Bool {
        guard case let .external(identity) = owner else { return false }
        return identity.pid != nil && identity.windowId == nil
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
              !controller.isOverviewOpen()
        else {
            DimSheets.shared.hide()
            return
        }
        if DimSheets.holdsPlacement(for: controller.workspaceManager.nativeFocusOwner) { return }
        guard let focused = controller.workspaceManager.nativeManagedFocusToken,
              let workspace = controller.workspaceManager.workspace(for: focused),
              let focusedMonitor = controller.workspaceManager.monitor(for: workspace),
              let target = UInt32(exactly: focused.windowId)
        else {
            DimSheets.shared.hide()
            return
        }
        let strength = CGFloat(
            controller.settings.borders.inactiveWindowDimming
                .strength(darkAppearance: controller.borderUsesDarkAppearance)
        )
        var shown: Set<Monitor.ID> = []
        for monitor in controller.workspaceManager.monitors
            where controller.settings.borders.dimsInactiveWindows(on: monitor)
        {
            let sheet = DimSheets.shared.sheet(for: monitor.id)
            if monitor.id == focusedMonitor.id {
                placeSheet(sheet, below: target, on: monitor, strength: strength, controller: controller)
            } else {
                sheet.show(frame: monitor.frame, alpha: strength, below: nil)
            }
            shown.insert(monitor.id)
        }
        DimSheets.shared.hide(except: shown)
    }

    private func placeSheet(
        _ sheet: DimSheetWindow,
        below target: UInt32,
        on monitor: Monitor,
        strength: CGFloat,
        controller: WMController
    ) {
        let sheetId = UInt32(sheet.windowNumber)
        let stack = DimSheets.stack(on: monitor.frame)
            .filter { !DimSheets.shared.sheetIds.contains($0) || $0 == sheetId }
        let rail = controller.tabRailManager.rail(orderedAbove: Int(target), at: nil)
        let railId = rail.flatMap { UInt32(exactly: $0.windowNumber) }
        if let rail, let railId, DimSheets.isCovered(railId, by: target, in: stack) {
            rail.restoreOrdering(coveredRing: nil)
        }
        let plan = DimSheets.shared.placement(stack: stack.filter { $0 != railId }, target: target, sheet: sheetId)
        if plan.raisesTarget {
            if let token = controller.workspaceManager.nativeManagedFocusToken,
               let axRef = controller.workspaceManager.entry(for: token)?.axRef
            {
                controller.windowFocusOperations.raiseWindow(axRef.element)
            }
        }
        guard plan.reordersSheet || !sheet.isVisible || sheet.alphaValue != strength else { return }
        sheet.show(frame: monitor.frame, alpha: strength, below: target)
    }

    func noteDimStackChanged() {
        guard let controller, controller.settings.borders.focusFeedback == .dim else { return }
        noteBorderChanged()
    }
}
