// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension NiriLayoutEngine {
    func requestAutoFit(in workspaceId: WorkspaceDescriptor.ID) {
        guard shrinkToFit else { return }
        ensureState(for: workspaceId).autoFitRequested = true
    }

    func pendingAutoFit(
        context: NiriInteractionContext, columnCount: Int, paused: Bool
    ) -> (basisChanged: Bool, visibleCount: Int)? {
        let workspaceId = context.workspaceId
        if states[workspaceId] == nil { _ = ensureState(for: workspaceId) }
        let input = AutoFitInput(
            workspaceId: workspaceId,
            geometry: NiriShrinkToFitGeometry(
                context.workingFrame, gaps: context.gaps, orientation: context.orientation
            ),
            defaultVisibleCount: visibleContainerCount,
            columnCount: columnCount,
            paused: paused
        )
        return Self.takeAutoFitRequest(in: &states, monitors: &monitors, input: input)
    }

    private struct AutoFitInput {
        let workspaceId: WorkspaceDescriptor.ID
        let geometry: NiriShrinkToFitGeometry
        let defaultVisibleCount: Int
        let columnCount: Int
        let paused: Bool
    }

    private static func takeAutoFitRequest(
        in states: inout [WorkspaceDescriptor.ID: NiriWorkspaceState],
        monitors: inout [Monitor.ID: NiriMonitor],
        input: AutoFitInput
    ) -> (basisChanged: Bool, visibleCount: Int)? {
        guard let workspaceIndex = states.index(forKey: input.workspaceId) else { return nil }
        return takeAutoFitRequest(
            workspace: &states.values[workspaceIndex], monitors: &monitors, input: input
        )
    }

    private static func takeAutoFitRequest(
        workspace: inout NiriWorkspaceState,
        monitors: inout [Monitor.ID: NiriMonitor],
        input: AutoFitInput
    ) -> (basisChanged: Bool, visibleCount: Int)? {
        let visibleCount = if let monitorId = workspace.attachedMonitorId,
                              let monitorIndex = monitors.index(forKey: monitorId)
        {
            autoFitVisibleCount(on: &monitors.values[monitorIndex], input: input)
        } else {
            input.defaultVisibleCount
        }
        let basis = NiriAutoFitBasis(
            geometry: input.geometry,
            visibleCount: visibleCount,
            columnCount: input.columnCount
        )
        let basisChanged = workspace.autoFitBasis.map { $0 != basis } ?? false
        if workspace.autoFitBasis != basis {
            workspace.autoFitBasis = basis
            workspace.autoFitRequested = true
        }
        guard workspace.autoFitRequested, !input.paused else { return nil }
        workspace.autoFitRequested = false
        return (basisChanged, visibleCount)
    }

    private static func autoFitVisibleCount(on monitor: inout NiriMonitor, input: AutoFitInput) -> Int {
        guard monitor.containsWorkspace(input.workspaceId) else { return input.defaultVisibleCount }
        return monitor.visibleContainerCount(for: input.workspaceId) ?? input.defaultVisibleCount
    }
}

struct NiriAutoFitBasis: Equatable {
    let geometry: NiriShrinkToFitGeometry
    let visibleCount: Int
    let columnCount: Int
}

extension NiriLayoutEngine {
    func hasSettledAutoFit(context: NiriInteractionContext, admittedColumns: Int) -> Bool {
        guard shrinkToFit else { return true }
        guard let state = states[context.workspaceId], !state.autoFitRequested else { return false }
        let count = pageVisibleCount(in: context.workspaceId)
        let expectedBasis = NiriAutoFitBasis(
            geometry: NiriShrinkToFitGeometry(
                context.workingFrame, gaps: context.gaps, orientation: context.orientation
            ),
            visibleCount: count,
            columnCount: admittedColumns
        )
        return state.autoFitBasis == expectedBasis
    }
}
