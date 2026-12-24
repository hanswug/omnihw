// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import OmniWMAutomation

enum NewWindowAction: Equatable, Hashable {
    case cyclePlace
    case setPlace(IPCNewWindowPlace)
    case cycleJoin
    case setJoin(IPCNewWindowJoin)
    case toggleJoinWhenFull

    var displayName: String {
        switch self {
        case .cyclePlace: "Cycle Where New Windows Open"
        case let .setPlace(place): "Open New Windows: \(place.displayName)"
        case .cycleJoin: "Cycle How New Windows Open"
        case let .setJoin(join): "Open New Windows: \(join.displayName)"
        case .toggleJoinWhenFull: "Toggle Join When VC Full"
        }
    }

    var ipcName: IPCWorkspaceLayoutCommandName {
        switch self {
        case .cyclePlace: .cycleNewWindowPlace
        case .setPlace: .setNewWindowPlace
        case .cycleJoin: .cycleNewWindowJoin
        case .setJoin: .setNewWindowJoin
        case .toggleJoinWhenFull: .toggleJoinWhenVCFull
        }
    }
}

extension IPCNewWindowPlace {
    var displayName: String {
        switch self {
        case .first: "First"
        case .last: "Last"
        case .left: "Left"
        case .right: "Right"
        case .focused: "On Focused"
        }
    }

    var symbol: String {
        switch self {
        case .first: "arrow.left.to.line"
        case .last: "arrow.right.to.line"
        case .left: "arrow.left"
        case .right: "arrow.right"
        case .focused: "scope"
        }
    }

    var next: Self {
        let places = Self.allCases
        let index = places.firstIndex(of: self) ?? places.startIndex
        return places[(index + 1) % places.count]
    }
}

extension IPCNewWindowJoin {
    var displayName: String {
        switch self {
        case .newColumn: "New Column"
        case .tabbed: "Tabbed"
        case .stacked: "Stacked"
        }
    }

    var symbol: String {
        switch self {
        case .newColumn: "rectangle.split.2x1"
        case .tabbed: "rectangle.topthird.inset.filled"
        case .stacked: "rectangle.split.1x2"
        }
    }
}

extension NewWindowRule {
    var nextJoin: IPCNewWindowJoin {
        let joins = selectableJoins
        guard let index = joins.firstIndex(of: effectiveJoin) else { return joins[0] }
        return joins[(index + 1) % joins.count]
    }
}
