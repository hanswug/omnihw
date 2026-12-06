// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension NiriLayoutEngine {
    func pageFillIfRequested(
        context: NiriInteractionContext, projection: [NiriProjectedColumn], state: inout ViewportState
    ) {
        assertSanctionedMutation()
        let paused = interactiveResize?.workspaceId == context.workspaceId
            || state.preservesGestureOffset || state.offsetTransition.kind == .deceleration
        let columns = projection.filter { !$0.windows.isEmpty }
        guard let request = pendingAutoFit(context: context, columnCount: columns.count, paused: paused),
              !columns.isEmpty
        else { return }

        let activeIndex = projectedActiveColumnIndex(state: state, columns: columns, in: context.workspaceId)
        let cut = pageCut(
            columns, visibleCount: request.visibleCount, geometry: context.sizingGeometry, in: context.workspaceId
        )
        let workspace = ensureState(for: context.workspaceId)
        let fullSpan = { (page: Range<Int>) in page.contains { self.spansFullPage(columns[$0], context.orientation) } }
        for page in cut.pages {
            guard !fullSpan(page) else {
                releasePageFit(Array(columns[page]), context: context, workspace: workspace)
                continue
            }
            fillPage(Array(columns[page]), context: context, workspace: workspace)
        }
        workspace.shrinkToFitGeometry = NiriShrinkToFitGeometry(
            context.workingFrame, gaps: context.gaps, orientation: context.orientation
        )
        guard let current = cut.page(containing: activeIndex).map({ cut.pages[$0] }), !fullSpan(current)
        else { return }
        alignViewport(toFirstOf: Array(columns[current]), context: context, state: &state)
    }

    func pageCut(
        _ columns: [NiriProjectedColumn],
        visibleCount: Int,
        geometry: NiriSizingGeometry,
        in workspaceId: WorkspaceDescriptor.ID
    ) -> NiriPageCut {
        let minimums = columns.map {
            constrainedProjectedPrimarySpan(
                0, for: $0, workingFrame: geometry.workingFrame, gap: geometry.gaps, orientation: geometry.orientation
            )
        }
        let frame = geometry.workingFrame
        return NiriPageCut(
            minimumSpans: minimums,
            visibleCount: visibleCount,
            workingSpan: geometry.orientation == .horizontal ? frame.width : frame.height,
            gap: geometry.gaps,
            tolerance: 1 / displayScale(in: workspaceId)
        )
    }

    func pageVisibleCount(in workspaceId: WorkspaceDescriptor.ID) -> Int {
        let monitor = states[workspaceId]?.attachedMonitorId.flatMap { monitors[$0] }
        guard monitor?.containsWorkspace(workspaceId) == true else { return visibleContainerCount }
        return monitor?.resolvedSettings?.visibleContainerCount ?? visibleContainerCount
    }

    func currentPage(
        of columns: [NiriProjectedColumn],
        activeIndex: Int,
        geometry: NiriSizingGeometry,
        in workspaceId: WorkspaceDescriptor.ID
    ) -> NiriCurrentPage? {
        let admitted = columns.indices.filter { !columns[$0].windows.isEmpty }
        guard shrinkToFit, let active = admitted.firstIndex(of: activeIndex) else { return nil }
        let cut = pageCut(
            admitted.map { columns[$0] }, visibleCount: pageVisibleCount(in: workspaceId),
            geometry: geometry, in: workspaceId
        )
        guard let page = cut.page(containing: active).map({ cut.pages[$0] }),
              !page.contains(where: { spansFullPage(columns[admitted[$0]], geometry.orientation) })
        else { return nil }
        return NiriCurrentPage(columns: admitted[page.lowerBound] ..< admitted[page.upperBound - 1] + 1)
    }

    private func fillPage(
        _ page: [NiriProjectedColumn],
        context: NiriInteractionContext,
        workspace: NiriWorkspaceState
    ) {
        guard let targets = shrinkToFitTargets(page, resizedIndex: nil, context: context) else { return }
        for index in page.indices {
            let column = page[index].column
            switch context.orientation {
            case .horizontal:
                applyPrimarySpanFitWidth(
                    targets[index], fitted: true, to: column, in: context.workspaceId, motion: context.motion
                )
            case .vertical:
                applyPrimarySpanFitHeight(
                    targets[index], fitted: true, to: column, in: context.workspaceId, motion: context.motion
                )
            }
            workspace.shrinkToFitColumnIds.insert(column.id)
        }
    }

    private func releasePageFit(
        _ page: [NiriProjectedColumn], context: NiriInteractionContext, workspace: NiriWorkspaceState
    ) {
        for projected in page where workspace.shrinkToFitColumnIds.remove(projected.column.id) != nil {
            let raw = rawProjectedPrimarySpan(
                for: projected, workingFrame: context.workingFrame, gap: context.gaps, orientation: context.orientation
            )
            let span = constrainedProjectedPrimarySpan(
                raw, for: projected, workingFrame: context.workingFrame, gap: context.gaps,
                orientation: context.orientation
            )
            switch context.orientation {
            case .horizontal:
                applyPrimarySpanFitWidth(
                    span, fitted: false, to: projected.column, in: context.workspaceId, motion: context.motion
                )
            case .vertical:
                applyPrimarySpanFitHeight(
                    span, fitted: false, to: projected.column, in: context.workspaceId, motion: context.motion
                )
            }
        }
    }

    private func spansFullPage(_ column: NiriProjectedColumn, _ orientation: Monitor.Orientation) -> Bool {
        orientation == .horizontal ? column.column.isFullWidth : column.column.isFullHeight
    }
}

struct NiriCurrentPage {
    let columns: Range<Int>

    func offPageEdge(at index: Int) -> AxisHideEdge? {
        if index < columns.lowerBound { return .minimum }
        if index >= columns.upperBound { return .maximum }
        return nil
    }
}
