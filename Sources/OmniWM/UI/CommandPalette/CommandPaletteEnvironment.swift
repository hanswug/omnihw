// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import ApplicationServices
import Carbon
import Observation

@MainActor
struct CommandPaletteEnvironment {
    var frontmostApplication: () -> NSRunningApplication? = { NSWorkspace.shared.frontmostApplication }
    var runningApplication: (pid_t) -> NSRunningApplication? = { NSRunningApplication(processIdentifier: $0) }
    var ownBundleIdentifier: () -> String? = { Bundle.main.bundleIdentifier }
    var ownProcessIdentifier: () -> pid_t = { NSRunningApplication.current.processIdentifier }
    var presentationShortcuts: (WMController) -> PresentationShortcuts = { $0.presentationShortcuts() }
    var applicationActivationNotifications: NotificationCenter = NSWorkspace.shared.notificationCenter
    var performCommand: (WMController, HotkeyCommand) -> ExternalCommandResult = { controller, command in
        controller.commandHandler.performCommand(command)
    }

    var presentCommandFailure: (String) -> Void = { message in
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Command Palette"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    var restoreCommandFocus: ((CommandPaletteFocusTarget) -> Bool)?
    var isAccessibilityTrusted: () -> Bool = {
        AccessibilityAccess.isGranted
    }

    var isLockScreenActive: (WMController) -> Bool = { controller in
        controller.isLockScreenActive
    }

    var focusedWindowID: (pid_t) -> CGWindowID? = { pid in
        let appElement = AXUIElementCreateApplication(pid)
        var windowValue: AnyObject?
        guard AXUIElementCopyAttributeValue(
                  appElement,
                  kAXFocusedWindowAttribute as CFString,
                  &windowValue
              ) == .success,
              let windowValue,
              CFGetTypeID(windowValue) == AXUIElementGetTypeID()
        else {
            return nil
        }
        return getWindowId(from: unsafeDowncast(windowValue, to: AXUIElement.self))
    }
}
