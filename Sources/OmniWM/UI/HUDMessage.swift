// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
import OmniWMAutomation

enum HUDMessage: Equatable {
    case columnMode(isTabbed: Bool, columnId: NodeId)
    case overflowUndone(columnId: NodeId, window: WindowToken?)
    case focusFeedback(IPCFocusFeedbackMode)
    case tabWhenVCFull(Bool)

    var symbol: String {
        switch self {
        case let .columnMode(isTabbed, _): isTabbed ? "rectangle.topthird.inset.filled" : "rectangle.split.2x1"
        case .overflowUndone: "arrow.uturn.backward.circle"
        case let .focusFeedback(mode):
            switch mode {
            case .border: "square"
            case .dim: "sun.min"
            case .off: "square.dashed"
            }
        case let .tabWhenVCFull(isOn): isOn ? "rectangle.stack.fill" : "rectangle.stack"
        }
    }

    var text: String {
        switch self {
        case let .columnMode(isTabbed, _): isTabbed ? "Tabbed on" : "Tabbed off"
        case .overflowUndone: "Not enough room"
        case let .focusFeedback(mode): "Focus feedback: \(mode.displayName)"
        case let .tabWhenVCFull(isOn): isOn ? "Tab When VC Full on" : "Tab When VC Full off"
        }
    }

    var followed: (columnId: NodeId, window: WindowToken?)? {
        switch self {
        case let .columnMode(_, columnId): (columnId, nil)
        case let .overflowUndone(columnId, window): (columnId, window)
        case .focusFeedback,
             .tabWhenVCFull: nil
        }
    }
}
