// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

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
}
