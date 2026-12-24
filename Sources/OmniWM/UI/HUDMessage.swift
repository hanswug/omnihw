// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
import OmniWMAutomation

enum HUDMessage: Equatable {
    case columnMode(isTabbed: Bool, columnId: NodeId)
    case overflowUndone(columnId: NodeId, window: WindowToken?)
    case focusFeedback(IPCFocusFeedbackMode)
    case newWindowPlace(IPCNewWindowPlace)
    case newWindowJoin(IPCNewWindowJoin)
    case joinWhenVCFull(IPCNewWindowJoin?)
    case arrivalWithoutRoom
    case fullscreen(Bool)
    case fullContainer(Bool)
    case visibleContainers(Int)
    case padding(String?)
    case layout(ActiveLayoutKind)
    case workspace(name: String, number: Int, count: Int)
    case page(number: Int, count: Int)
    case floating(Bool)
    case refusedMinimum(app: String, width: Int)
    case newTab(app: String)
    case newInStack(app: String)
    case newPage(app: String, page: Int)

    var symbol: String {
        switch self {
        case let .columnMode(isTabbed, _): isTabbed ? "rectangle.topthird.inset.filled" : "rectangle.split.2x1"
        case .overflowUndone,
             .arrivalWithoutRoom: "arrow.uturn.backward.circle"
        case let .focusFeedback(mode):
            switch mode {
            case .border: "square"
            case .dim: "sun.min"
            case .off: "square.dashed"
            }
        case let .newWindowPlace(place): place.symbol
        case let .newWindowJoin(join): join.symbol
        case let .joinWhenVCFull(join): join == nil ? "rectangle.stack" : "rectangle.stack.fill"
        case let .fullscreen(isOn): isOn ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left"
        case let .fullContainer(isOn): isOn ? "arrow.left.and.right" : "arrow.right.and.line.vertical.and.arrow.left"
        case .visibleContainers: "inset.filled.leftthird.middlethird.rightthird.rectangle"
        case .padding: "square.arrowtriangle.4.outward"
        case let .layout(kind): kind == .niri ? "rectangle.split.3x1" : "square.split.2x2"
        case .workspace: "rectangle.on.rectangle"
        case .page: "book.pages"
        case let .floating(isFloating): isFloating ? "macwindow.on.rectangle" : "rectangle.split.2x1"
        case .refusedMinimum: "arrow.right.and.line.vertical.and.arrow.left"
        case .newTab: "plus.rectangle.on.rectangle"
        case .newInStack: IPCNewWindowJoin.stacked.symbol
        case .newPage: "rectangle.badge.plus"
        }
    }

    var text: String {
        switch self {
        case let .columnMode(isTabbed, _): isTabbed ? "Tabbed on" : "Tabbed off"
        case .overflowUndone,
             .arrivalWithoutRoom: "Not enough room"
        case let .focusFeedback(mode): "Focus feedback: \(mode.displayName)"
        case let .newWindowPlace(place): "New windows: \(place.displayName)"
        case let .newWindowJoin(join): "New windows: \(join.displayName)"
        case let .joinWhenVCFull(join): join.map { "When VC full: \($0.displayName)" } ?? "When VC full: off"
        case let .fullscreen(isOn): isOn ? "Fullscreen on" : "Fullscreen off"
        case let .fullContainer(isOn): isOn ? "Full container on" : "Full container off"
        case let .visibleContainers(count): "VC \(count)"
        case let .padding(name): name ?? "No padding"
        case let .layout(kind): kind == .niri ? "Niri" : "Dwindle"
        case let .workspace(name, number, count):
            "\(Int(name) != nil ? "Workspace \(name)" : name)\n\(number) of \(count)"
        case let .page(number, count): "Page \(number) of \(count)"
        case let .floating(isFloating): isFloating ? "Floating" : "Tiled"
        case let .refusedMinimum(app, width): "\(app): minimum \(width)"
        case let .newTab(app): "\(app): new tab"
        case let .newInStack(app): "\(app): stacked"
        case let .newPage(app, page): "\(app) → page \(page)"
        }
    }

    var followed: (columnId: NodeId, window: WindowToken?)? {
        switch self {
        case let .columnMode(_, columnId): (columnId, nil)
        case let .overflowUndone(columnId, window): (columnId, window)
        default: nil
        }
    }
}
