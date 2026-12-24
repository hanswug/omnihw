// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

public enum IPCPaddingPositions {
    public static let range = 0 ... 9
}

public enum IPCWorkspaceLayoutCommandName: String, CaseIterable, Hashable, Sendable {
    case toggle = "toggle-workspace-layout"
    case set = "set-workspace-layout"
    case cyclePadding = "cycle-workspace-padding"
    case setPadding = "set-workspace-padding"
    case cycleNewWindowPlace = "cycle-new-window-where"
    case setNewWindowPlace = "set-new-window-where"
    case cycleNewWindowJoin = "cycle-new-window-how"
    case setNewWindowJoin = "set-new-window-how"
    case toggleJoinWhenVCFull = "toggle-join-when-vc-full"
}

public enum IPCWorkspaceLayoutCommand: Equatable, Sendable {
    case toggle
    case set(layout: IPCWorkspaceLayout)
    case cyclePadding
    case setPadding(position: Int)
    case cycleNewWindowPlace
    case setNewWindowPlace(IPCNewWindowPlace)
    case cycleNewWindowJoin
    case setNewWindowJoin(IPCNewWindowJoin)
    case toggleJoinWhenVCFull

    public var name: IPCWorkspaceLayoutCommandName {
        switch self {
        case .toggle:
            .toggle
        case .set:
            .set
        case .cyclePadding:
            .cyclePadding
        case .setPadding:
            .setPadding
        case .cycleNewWindowPlace:
            .cycleNewWindowPlace
        case .setNewWindowPlace:
            .setNewWindowPlace
        case .cycleNewWindowJoin:
            .cycleNewWindowJoin
        case .setNewWindowJoin:
            .setNewWindowJoin
        case .toggleJoinWhenVCFull:
            .toggleJoinWhenVCFull
        }
    }

    init(name: IPCWorkspaceLayoutCommandName, arguments: borrowing IPCCommandArgumentSource)
        throws(IPCCommandRequestConstructionError)
    {
        switch name {
        case .toggle:
            self = try arguments.requireNoArguments(.toggle)
        case .set:
            self = try .set(layout: arguments.layout())
        case .cyclePadding:
            self = try arguments.requireNoArguments(.cyclePadding)
        case .setPadding:
            let position = try arguments.integer()
            guard IPCPaddingPositions.range.contains(position) else { throw .invalidArgumentType }
            self = .setPadding(position: position)
        case .cycleNewWindowPlace:
            self = try arguments.requireNoArguments(.cycleNewWindowPlace)
        case .setNewWindowPlace:
            self = try .setNewWindowPlace(arguments.newWindowPlace())
        case .cycleNewWindowJoin:
            self = try arguments.requireNoArguments(.cycleNewWindowJoin)
        case .setNewWindowJoin:
            self = try .setNewWindowJoin(arguments.newWindowJoin())
        case .toggleJoinWhenVCFull:
            self = try arguments.requireNoArguments(.toggleJoinWhenVCFull)
        }
    }
}
