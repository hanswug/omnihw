// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
import OmniWMAutomation

struct NiriArrivalJoin {
    let context: NiriInteractionContext
    let constraints: (WindowToken) -> WindowSizeConstraints?
}

struct NiriArrivalStack: Equatable {
    let token: WindowToken
    let columnId: NodeId
    let previousDisplay: ColumnDisplay
}

struct NiriArrivalNotes {
    var stacks: [NiriArrivalStack] = []
    var withoutRoom: Set<WindowToken> = []
}

extension NiriLayoutEngine {
    private enum ArrivalSpot {
        case column(NiriColumnPlacement)
        case join(NiriContainer, IPCNewWindowJoin)
    }

    func setNewWindowRule(
        _ rule: NewWindowRule,
        for workspaceId: WorkspaceDescriptor.ID,
        on monitorId: Monitor.ID
    ) {
        guard let monitor = monitors[monitorId] else { return }
        let stored = rule == .standard ? nil : rule
        guard monitor.newWindowRules[workspaceId] != stored else { return }
        assertSanctionedMutation()
        monitor.newWindowRules[workspaceId] = stored
    }

    func newWindowRule(in workspaceId: WorkspaceDescriptor.ID) -> NewWindowRule {
        guard let monitorId = monitorContaining(workspace: workspaceId) else { return .standard }
        return monitors[monitorId]?.newWindowRules[workspaceId] ?? .standard
    }

    func takeArrivalNotes() -> NiriArrivalNotes {
        defer { arrivalNotes = NiriArrivalNotes() }
        return arrivalNotes
    }

    func placeArrival(
        _ token: WindowToken,
        target: NiriInsertionTarget,
        sizing: NiriContainerSizingState?
    ) -> NiriWindow {
        switch arrivalSpot(for: token, target: target) {
        case let .column(placement):
            return addWindow(
                token: token,
                to: target.workspaceId,
                afterSelection: target.selectedNodeId,
                focusedToken: target.focusedToken,
                containerSizingState: sizing,
                placement: placement
            )
        case let .join(column, join):
            return joinArrival(token, into: column, as: join, target: target)
        }
    }

    func newWindowJoinMatchingColumn(
        in workspaceId: WorkspaceDescriptor.ID,
        selectedNodeId: NodeId?
    ) -> IPCNewWindowJoin {
        let columns = projectedColumns(in: workspaceId)
        let target = NiriInsertionTarget(workspaceId: workspaceId, selectedNodeId: selectedNodeId, focusedToken: nil)
        guard let current = referenceIndex(for: target, in: columns) else { return .tabbed }
        let joined = columns[joinIndex(for: newWindowRule(in: workspaceId).place, from: current, in: columns)]
        return joined.column.isTabbed || joined.windows.count < 2 ? .tabbed : .stacked
    }

    private func arrivalSpot(for token: WindowToken, target: NiriInsertionTarget) -> ArrivalSpot {
        let columns = projectedColumns(in: target.workspaceId)
        guard let current = referenceIndex(for: target, in: columns) else { return .column(.append) }
        let rule = newWindowRule(in: target.workspaceId)
        let ownColumn = ArrivalSpot.column(columnPlacement(for: rule.place, from: current))
        let join = rule.join(
            columnCount: columns.count,
            visibleCount: effectiveVisibleContainerCount(in: target.workspaceId)
        )
        guard join != .newColumn, let context = target.join?.context,
              !isExcludedFromProjection(token, in: target.workspaceId)
        else { return ownColumn }
        let index = joinIndex(for: rule.place, from: current, in: columns)
        let joined = columns[index]
        guard !joined.column.windowNodes.contains(where: \.isFullscreen) else { return ownColumn }
        guard join == .tabbed || hasStackRoom(for: token, in: joined, target: target, context: context) else {
            arrivalNotes.withoutRoom.insert(token)
            return .column(.position(index + 1))
        }
        return .join(joined.column, join)
    }

    private func referenceIndex(for target: NiriInsertionTarget, in columns: [NiriProjectedColumn]) -> Int? {
        let nodes = states[target.workspaceId]?.nodesByToken
        let known = [target.anchor, target.focusedToken].lazy.compactMap { $0 }.compactMap { nodes?[$0] }.first
        let selected = target.selectedNodeId.flatMap { root(for: target.workspaceId)?.findNode(by: $0) }
        let reference = known.flatMap { column(of: $0) } ?? selected.flatMap { column(of: $0) }
        return columns.firstIndex { $0.column === reference } ?? columns.indices.last
    }

    private func columnPlacement(for place: IPCNewWindowPlace, from current: Int) -> NiriColumnPlacement {
        switch place {
        case .first: .position(0)
        case .last: .append
        case .left: .position(current)
        case .right,
             .focused: .position(current + 1)
        }
    }

    private func joinIndex(for place: IPCNewWindowPlace, from current: Int, in columns: [NiriProjectedColumn]) -> Int {
        let wanted = switch place {
        case .first: columns.startIndex
        case .last: columns.endIndex - 1
        case .left: current - 1
        case .right: current + 1
        case .focused: current
        }
        return columns.indices.contains(wanted) ? wanted : current
    }

    private func hasStackRoom(
        for token: WindowToken,
        in joined: NiriProjectedColumn,
        target: NiriInsertionTarget,
        context: NiriInteractionContext
    ) -> Bool {
        let arriving = target.join?.constraints(token) ?? .unconstrained
        return stackHasRoom(for: joined.windows.map(\.constraints) + [arriving], geometry: context.sizingGeometry)
    }

    var newTabInsertionPolicy: TargetColumnInsertionPolicy {
        renderStyle.tabIndicatorEdge == .top ? .visualBottom : .append
    }

    private func joinArrival(
        _ token: WindowToken,
        into column: NiriContainer,
        as join: IPCNewWindowJoin,
        target: NiriInsertionTarget
    ) -> NiriWindow {
        let state = ensureState(for: target.workspaceId)
        let previousDisplay = column.displayMode
        let display: ColumnDisplay = join == .tabbed ? .tabbed : .normal
        if let context = target.join?.context {
            setColumnDisplay(
                display, for: column, in: target.workspaceId, motion: context.motion,
                orientation: context.orientation, gaps: context.gaps
            )
        }
        let window = NiriWindow(token: token)
        let policy = join == .tabbed ? newTabInsertionPolicy : .visualBottom
        let index = policy.insertionIndex(in: column)
        column.insertChild(window, at: index)
        state.index(window)
        column.setActiveTileIdx(index)
        updateTabbedColumnVisibility(column: column)
        requestAutoFit(in: target.workspaceId)
        _ = takeOpeningWindow(token)
        if join == .stacked {
            arrivalNotes.stacks.append(
                NiriArrivalStack(token: token, columnId: column.id, previousDisplay: previousDisplay)
            )
        }
        return window
    }
}
