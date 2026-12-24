// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension IPCSizeChange {
    public init?(token: String) {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let isProportion = trimmed.hasSuffix("%")
        let numericText = isProportion ? String(trimmed.dropLast()) : trimmed
        guard let value = Double(numericText), value.isFinite else { return nil }
        if trimmed.hasPrefix("+") || trimmed.hasPrefix("-") {
            self = isProportion ? .adjustProportion(value) : .adjustFixed(value)
        } else {
            self = isProportion ? .setProportion(value) : .setFixed(value)
        }
    }
}

extension IPCCommandArgumentValue {
    public init?(token: String, kind: IPCCommandArgumentKind) {
        switch kind {
        case .appID:
            guard !token.isEmpty else { return nil }
            self = .appID(token)
        case .direction:
            guard let direction = IPCDirection(rawValue: token) else { return nil }
            self = .direction(direction)
        case .workspaceNumber,
             .columnIndex,
             .windowIndex:
            guard let value = Int(token), value > 0 else { return nil }
            self = .integer(value)
        case .scratchpadIndex,
             .visibleContainerCount:
            let range = kind == .scratchpadIndex ? IPCScratchpadSlots.range : IPCVisibleContainerCounts.range
            guard let value = Int(token), range.contains(value) else { return nil }
            self = .integer(value)
        case .layout:
            guard let layout = IPCWorkspaceLayout(rawValue: token) else { return nil }
            self = .layout(layout)
        case .paletteMode:
            guard let mode = IPCCommandPaletteMode(rawValue: token) else { return nil }
            self = .paletteMode(mode)
        case .resizeAxis:
            guard let axis = IPCResizeAxis(rawValue: token) else { return nil }
            self = .resizeAxis(axis)
        case .resizeOperation:
            guard let operation = IPCResizeOperation(rawValue: token) else { return nil }
            self = .resizeOperation(operation)
        case .sizeChange:
            guard let change = IPCSizeChange(token: token) else { return nil }
            self = .sizeChange(change)
        case .dimmingStrength,
             .focusFeedbackMode:
            self.init(inactiveDimmingToken: token, kind: kind)
        case .newWindowPlace,
             .newWindowJoin:
            self.init(newWindowToken: token, kind: kind)
        }
    }

    private init?(newWindowToken token: String, kind: IPCCommandArgumentKind) {
        switch kind {
        case .newWindowPlace:
            guard let place = IPCNewWindowPlace(rawValue: token) else { return nil }
            self = .newWindowPlace(place)
        case .newWindowJoin:
            guard let join = IPCNewWindowJoin(rawValue: token) else { return nil }
            self = .newWindowJoin(join)
        default:
            return nil
        }
    }

    private init?(inactiveDimmingToken token: String, kind: IPCCommandArgumentKind) {
        switch kind {
        case .dimmingStrength:
            guard let strength = Double(token) else { return nil }
            self = .dimmingStrength(strength)
        case .focusFeedbackMode:
            guard let mode = IPCFocusFeedbackMode(rawValue: token) else { return nil }
            self = .focusFeedbackMode(mode)
        default:
            return nil
        }
    }
}
