// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

public enum IPCDirection: String, Codable, CaseIterable, Equatable, Sendable {
    case left
    case right
    case up
    case down
}

public enum IPCResizeAxis: String, Codable, CaseIterable, Equatable, Sendable {
    case horizontal
    case vertical
}

public enum IPCWorkspaceLayout: String, Codable, CaseIterable, Equatable, Sendable {
    case defaultLayout = "default"
    case niri
    case dwindle
}

public enum IPCCommandPaletteMode: String, Codable, CaseIterable, Equatable, Sendable {
    case commands
}

public enum IPCResizeOperation: String, Codable, CaseIterable, Equatable, Sendable {
    case grow
    case shrink
}

public enum IPCSizeChangeKind: String, Codable, Equatable, Sendable {
    case setFixed = "set-fixed"
    case setProportion = "set-proportion"
    case adjustFixed = "adjust-fixed"
    case adjustProportion = "adjust-proportion"
}

public struct IPCSizeChange: Codable, Equatable, Sendable {
    public let kind: IPCSizeChangeKind
    public let value: Double

    public init(kind: IPCSizeChangeKind, value: Double) {
        self.kind = kind
        self.value = value
    }

    public static func setFixed(_ value: Double) -> IPCSizeChange {
        IPCSizeChange(kind: .setFixed, value: value)
    }

    public static func setProportion(_ value: Double) -> IPCSizeChange {
        IPCSizeChange(kind: .setProportion, value: value)
    }

    public static func adjustFixed(_ value: Double) -> IPCSizeChange {
        IPCSizeChange(kind: .adjustFixed, value: value)
    }

    public static func adjustProportion(_ value: Double) -> IPCSizeChange {
        IPCSizeChange(kind: .adjustProportion, value: value)
    }
}

public enum IPCCommandArgumentValue: Equatable, Sendable {
    case direction(IPCDirection)
    case appID(String)
    case integer(Int)
    case layout(IPCWorkspaceLayout)
    case paletteMode(IPCCommandPaletteMode)
    case resizeAxis(IPCResizeAxis)
    case resizeOperation(IPCResizeOperation)
    case sizeChange(IPCSizeChange)
    case dimmingStrength(Double)
    case focusFeedbackMode(IPCFocusFeedbackMode)
    case newWindowPlace(IPCNewWindowPlace)
    case newWindowJoin(IPCNewWindowJoin)
}

public enum IPCCommandRequestConstructionError: Error, Equatable, Sendable {
    case invalidArgumentCount
    case invalidArgumentType
}

public enum IPCCommandArgumentKind: String, Codable, CaseIterable, Equatable, Sendable {
    case appID = "app-id"
    case direction
    case workspaceNumber = "workspace-number"
    case columnIndex = "column-index"
    case windowIndex = "window-index"
    case scratchpadIndex = "scratchpad-index"
    case visibleContainerCount = "visible-container-count"
    case paddingPosition = "padding-position"
    case layout
    case paletteMode = "palette-mode"
    case resizeAxis = "resize-axis"
    case resizeOperation = "resize-operation"
    case sizeChange = "size-change"
    case dimmingStrength = "dimming-strength"
    case focusFeedbackMode = "focus-feedback-mode"
    case newWindowPlace = "new-window-where"
    case newWindowJoin = "new-window-how"

    public var literalValues: [String]? {
        switch self {
        case .direction: IPCDirection.allCases.map(\.rawValue)
        case .layout: IPCWorkspaceLayout.allCases.map(\.rawValue)
        case .paletteMode: IPCCommandPaletteMode.allCases.map(\.rawValue)
        case .resizeAxis: IPCResizeAxis.allCases.map(\.rawValue)
        case .resizeOperation: IPCResizeOperation.allCases.map(\.rawValue)
        case .scratchpadIndex: IPCScratchpadSlots.range.map(String.init)
        case .visibleContainerCount: IPCVisibleContainerCounts.range.map(String.init)
        case .paddingPosition: IPCPaddingPositions.range.map(String.init)
        case .focusFeedbackMode: IPCFocusFeedbackMode.allCases.map(\.rawValue)
        case .newWindowPlace: IPCNewWindowPlace.allCases.map(\.rawValue)
        case .newWindowJoin: IPCNewWindowJoin.allCases.map(\.rawValue)
        case .appID,
             .workspaceNumber,
             .columnIndex,
             .windowIndex,
             .sizeChange,
             .dimmingStrength: nil
        }
    }
}
