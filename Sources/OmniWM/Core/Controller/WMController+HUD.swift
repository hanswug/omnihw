// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

extension WMController {
    func showHUD(_ message: HUDMessage, in workspaceId: WorkspaceDescriptor.ID? = nil) {
        guard settings.hud,
              let workspaceId = workspaceId ?? activeWorkspace()?.id,
              let monitor = workspaceManager.monitor(for: workspaceId)
        else { return }
        hud.show(
            message,
            on: monitor.frame,
            motion: motionPolicy.snapshot(),
            source: .init(workspaceId: workspaceId, monitorId: monitor.id)
        )
    }

    func showRefusedMinimumHUD(
        width: CGFloat,
        previous: CGFloat,
        for token: WindowToken,
        in workspaceId: WorkspaceDescriptor.ID
    ) {
        guard width > previous + 1 else { return }
        showHUD(.refusedMinimum(app: hudAppName(for: token), width: Int(width.rounded())), in: workspaceId)
    }

    func hudAppName(for token: WindowToken) -> String {
        NSRunningApplication(processIdentifier: token.pid)?.localizedName ?? "Window"
    }

    func noteNewWindowForHUD(_ token: WindowToken) {
        guard settings.hud else { return }
        hud.pendingNewWindows.insert(token)
    }

    func hudArrivals(
        among tokens: [WindowToken],
        in workspaceId: WorkspaceDescriptor.ID,
        engine: NiriLayoutEngine
    ) -> HUDArrivals? {
        guard !hud.pendingNewWindows.isEmpty else { return nil }
        let arriving = tokens.filter {
            hud.pendingNewWindows.contains($0) && engine.findNode(for: $0, in: workspaceId) == nil
        }
        guard !arriving.isEmpty else { return nil }
        return HUDArrivals(tokens: arriving, pageBefore: hudPagePosition(in: workspaceId))
    }

    func showArrivalHUD(_ arrivals: HUDArrivals?, in workspaceId: WorkspaceDescriptor.ID, engine: NiriLayoutEngine) {
        guard let arrivals else { return }
        hud.pendingNewWindows.subtract(arrivals.tokens)
        guard let window = arrivals.tokens.lazy.compactMap({ engine.findNode(for: $0, in: workspaceId) }).last
        else { return }
        let app = hudAppName(for: window.token)
        if let column = window.parent as? NiriContainer, column.children.count > 1 {
            showHUD(column.isTabbed ? .newTab(app: app) : .newInStack(app: app), in: workspaceId)
        } else if let geometry = hudSizingGeometry(in: workspaceId),
                  let page = engine.pagePosition(ofColumnHolding: window.token, geometry: geometry, in: workspaceId),
                  page.count > 1, page.number != arrivals.pageBefore?.number
        {
            showHUD(.newPage(app: app, page: page.number), in: workspaceId)
        }
    }
}

struct HUDArrivals {
    let tokens: [WindowToken]
    let pageBefore: NiriPagePosition?
}
