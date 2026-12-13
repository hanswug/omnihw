// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension WMController {
    func scheduleScratchpadAutoHide(afterFocusOf token: WindowToken?) {
        guard scratchpadAutoHideTarget(afterFocusOf: token) != nil else { return }
        Task { @MainActor [weak self] in
            self?.autoHideRevealedScratchpad(afterFocusOf: token)
        }
    }

    func autoHideRevealedScratchpad(afterFocusOf token: WindowToken?) {
        guard token == workspaceManager.nativeManagedFocusToken,
              let index = scratchpadAutoHideTarget(afterFocusOf: token),
              let monitor = focusedWindowMonitor(token) ?? workspaceManager.monitors.first
        else {
            return
        }
        hideRevealedScratchpad(index, fallbackMonitor: monitor)
        requestWorkspaceBarRefresh()
    }

    private func focusedWindowMonitor(_ token: WindowToken?) -> Monitor? {
        guard let token, let workspaceId = workspaceManager.entry(for: token)?.workspaceId else { return nil }
        return workspaceManager.monitor(for: workspaceId)
    }

    func scratchpadAutoHideTarget(afterFocusOf token: WindowToken?) -> ScratchpadIndex? {
        guard settings.scratchpadAutoHide,
              let token,
              workspaceManager.scratchpadIndex(for: token) == nil
        else {
            return nil
        }
        return workspaceManager.revealedScratchpadIndex()
    }
}
