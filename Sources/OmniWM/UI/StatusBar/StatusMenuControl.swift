// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Observation
import SwiftUI

enum StatusMenuControlPreview: Equatable {
    case focusedWindow
    case workspaceBar
    case focusMouse
    case focusEdge
    case mouseToFocused
    case followMonitor
    case moveEdge
    case mouseWarp
    case hiddenMenuIcons
    case dimInactiveWindows
    case centeredFloat
    case hiddenScratchpad
    case cascadedScratchpad
}

enum StatusMenuControl: String, CaseIterable, Identifiable {
    case bordersEnabled
    case workspaceBarEnabled
    case focusFollowsMouse
    case focusCrossesMonitorAtEdge
    case moveMouseToFocusedWindow
    case focusFollowsWindowToMonitor
    case moveCrossesMonitorAtEdge
    case mouseWarpEnabled
    case hiddenBarEnabled
    case inactiveDimmingEnabled
    case centerNewFloatingWindows
    case autoHideScratchpads
    case autoMoveScratchpads

    var id: String {
        rawValue
    }

    var icon: String {
        switch self {
        case .bordersEnabled:
            "square.dashed"
        case .workspaceBarEnabled:
            "menubar.rectangle"
        case .focusFollowsMouse:
            "pointer.arrow.motionlines"
        case .focusCrossesMonitorAtEdge:
            "display.2"
        case .moveMouseToFocusedWindow:
            "arrow.up.left.and.down.right.magnifyingglass"
        case .focusFollowsWindowToMonitor:
            "arrow.right.square"
        case .moveCrossesMonitorAtEdge:
            "interface.window.on.rectangle"
        case .mouseWarpEnabled:
            "arrow.left.arrow.right"
        case .hiddenBarEnabled:
            "eye.slash"
        case .inactiveDimmingEnabled:
            "sun.min"
        case .centerNewFloatingWindows:
            "rectangle.center.inset.filled"
        case .autoHideScratchpads:
            "rectangle.dashed"
        case .autoMoveScratchpads:
            "rectangle.stack"
        }
    }

    var label: String {
        switch self {
        case .bordersEnabled:
            "Borders"
        case .workspaceBarEnabled:
            "Workspace Bar"
        case .focusFollowsMouse:
            "Focus Mouse"
        case .focusCrossesMonitorAtEdge:
            "Focus Edge"
        case .moveMouseToFocusedWindow:
            "Mouse to Focused"
        case .focusFollowsWindowToMonitor:
            "Follow Monitor"
        case .moveCrossesMonitorAtEdge:
            "Move Edge"
        case .mouseWarpEnabled:
            "Mouse Warp"
        case .hiddenBarEnabled:
            "Hide Menu Icons"
        case .inactiveDimmingEnabled:
            "Dim Inactive"
        case .centerNewFloatingWindows:
            "Center Floats"
        case .autoHideScratchpads:
            "Hide Scratchpads"
        case .autoMoveScratchpads:
            "Move Scratchpads"
        }
    }

    var accessibilityName: String {
        switch self {
        case .bordersEnabled:
            "Window Borders"
        case .workspaceBarEnabled:
            "Workspace Bar"
        case .focusFollowsMouse:
            "Focus Follows Mouse"
        case .focusCrossesMonitorAtEdge:
            "Focus Across Monitor at Edge"
        case .moveMouseToFocusedWindow:
            "Mouse to Focused"
        case .focusFollowsWindowToMonitor:
            "Follow Window to Monitor"
        case .moveCrossesMonitorAtEdge:
            "Move Window Across Monitor at Edge"
        case .mouseWarpEnabled:
            "Mouse Warp"
        case .hiddenBarEnabled:
            "Hide Menu Bar Icons"
        case .inactiveDimmingEnabled:
            "Dim Inactive Windows"
        case .centerNewFloatingWindows:
            "Center New Floating Windows"
        case .autoHideScratchpads:
            "Hide Scratchpads When a Tiled Window Takes Focus"
        case .autoMoveScratchpads:
            "Auto Move Scratchpads"
        }
    }

    var explanation: String {
        explanationResource
    }

    private var explanationResource: String {
        switch self {
        case .bordersEnabled:
            "Shows a colored outline around the currently focused managed window. Customize its appearance in Settings."
        case .workspaceBarEnabled:
            "Shows workspaces and their windows in a clickable bar on each display. Per-display overrides can change an individual bar."
        case .focusFollowsMouse:
            "Focuses a managed window when the pointer enters it—no click needed. Choose whether OmniHW explicitly raises it in Settings, or hold Focus Lock to cross windows without changing focus."
        case .focusCrossesMonitorAtEdge:
            "At the last window in any direction, Focus continues left, right, up, or down onto the adjacent display in OmniHW’s Routing Arrangement."
        case .moveMouseToFocusedWindow:
            "Moves the pointer into a window after OmniHW navigation changes focus. It stays put if already inside or the pointer caused the focus."
        case .focusFollowsWindowToMonitor:
            "After moving a window or column to another workspace, switches there and keeps it focused. When off, you stay in the source workspace."
        case .moveCrossesMonitorAtEdge:
            "At a workspace edge, Move Window sends the focused window left, right, up, or down to the adjacent routed display and follows it."
        case .mouseWarpEnabled:
            "Moves the pointer across matching display edges using OmniHW’s Routing Arrangement. Available only with multiple displays."
        case .hiddenBarEnabled:
            "Hides the menu-bar items selected in Settings. Right-click or Option-click OmniHW’s icon to reveal the hidden-icons bar."
        case .inactiveDimmingEnabled:
            "Dims every managed window except the focused one. Choose the direction, strength and excluded displays in Settings."
        case .centerNewFloatingWindows:
            "Centers every new floating window in its workspace's area. When off, only windows that would cross the area's edge are centered."
        case .autoHideScratchpads:
            "Hides a shown scratchpad as soon as you focus a window that isn't in a scratchpad."
        case .autoMoveScratchpads:
            "Places a scratchpad's windows by its slot's row each time it's shown. Set the rows in Settings > Workspaces > Scratchpads."
        }
    }

    var preview: StatusMenuControlPreview {
        switch self {
        case .bordersEnabled:
            .focusedWindow
        case .workspaceBarEnabled:
            .workspaceBar
        case .focusFollowsMouse:
            .focusMouse
        case .focusCrossesMonitorAtEdge:
            .focusEdge
        case .moveMouseToFocusedWindow:
            .mouseToFocused
        case .focusFollowsWindowToMonitor:
            .followMonitor
        case .moveCrossesMonitorAtEdge:
            .moveEdge
        case .mouseWarpEnabled:
            .mouseWarp
        case .hiddenBarEnabled:
            .hiddenMenuIcons
        case .inactiveDimmingEnabled:
            .dimInactiveWindows
        case .centerNewFloatingWindows:
            .centeredFloat
        case .autoHideScratchpads:
            .hiddenScratchpad
        case .autoMoveScratchpads:
            .cascadedScratchpad
        }
    }
}

struct ToggleTileSpec: Identifiable {
    let control: StatusMenuControl
    let isOn: Binding<Bool>

    var id: String {
        control.id
    }
}
