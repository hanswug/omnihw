// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import ApplicationServices
import Carbon
import Observation

@MainActor
final class CommandPaletteFocusSession {
    private let environment: CommandPaletteEnvironment
    private weak var wmController: WMController?
    private(set) var restoreFocusTarget: CommandPaletteFocusTarget?

    init(environment: CommandPaletteEnvironment) {
        self.environment = environment
    }

    func begin(wmController: WMController) {
        self.wmController = wmController
        restoreFocusTarget = captureFrontmostFocusTarget()
    }

    func clear() {
        restoreFocusTarget = nil
        wmController = nil
    }

    private func captureFrontmostFocusTarget() -> CommandPaletteFocusTarget? {
        guard let app = environment.frontmostApplication(),
              !app.isTerminated
        else {
            return nil
        }

        return captureFocusTarget(for: app)
    }

    private func captureFocusTarget(for app: NSRunningApplication) -> CommandPaletteFocusTarget {
        let focusedWindow = focusedWindow(for: app)
        return CommandPaletteFocusTarget(
            app: CommandPaletteAppSnapshot(app: app),
            focusedWindow: focusedWindow,
            focusedWindowID: focusedWindow.flatMap(getWindowId(from:))
        )
    }

    private func focusedWindow(for app: NSRunningApplication) -> AXUIElement? {
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var windowValue: AnyObject?
        guard AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedWindowAttribute as CFString,
            &windowValue
        ) == .success else {
            return nil
        }
        guard let windowValue,
              CFGetTypeID(windowValue) == AXUIElementGetTypeID()
        else {
            return nil
        }
        return unsafeDowncast(windowValue, to: AXUIElement.self)
    }

    func focus(target: CommandPaletteFocusTarget) -> Bool {
        guard let app = environment.runningApplication(target.app.processIdentifier),
              !app.isTerminated,
              !app.isHidden
        else {
            return false
        }

        WindowFocusDispatcher.shared.drain()
        if target.focusedWindow != nil,
           let windowId = target.focusedWindowID
        {
            if let wmController {
                wmController.performWindowOrdering(windowId: Int(windowId))
            } else {
                SkyLight.shared.orderWindow(UInt32(windowId), relativeTo: 0, order: .above)
            }

            focusWindow(
                pid: target.app.processIdentifier,
                windowId: UInt32(windowId)
            )
        }

        app.activate(options: [])
        return true
    }
}
