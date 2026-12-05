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
        let cut = pageCut(columns, visibleCount: request.visibleCount, context: context)
        let workspace = ensureState(for: context.workspaceId)
        let fullSpan = { (page: Range<Int>) in page.contains { self.spansFullPage(columns[$0], context.orientation) } }
        for page in cut.pages {
            guard !fullSpan(page) else {
                releasePageFit(Array(columns[page]), context: context, workspace: workspace)
                continue
            }
            let anchor = page.contains(activeIndex) && page.count > 1 ? activeIndex - page.lowerBound : nil
            fillPage(Array(columns[page]), anchor: anchor, context: context, workspace: workspace)
        }
        workspace.shrinkToFitGeometry = NiriShrinkToFitGeometry(
            context.workingFrame, gaps: context.gaps, orientation: context.orientation
        )
        guard let current = cut.page(containing: activeIndex).map({ cut.pages[$0] }), !fullSpan(current)
        else { return }
        alignViewport(toFirstOf: Array(columns[current]), context: context, state: &state)
    }

    func pageCut(
        _ columns: [NiriProjectedColumn], visibleCount: Int, context: NiriInteractionContext
    ) -> NiriPageCut {
        let minimums = columns.map {
            constrainedProjectedPrimarySpan(
                0, for: $0, workingFrame: context.workingFrame, gap: context.gaps, orientation: context.orientation
            )
        }
        return NiriPageCut(
            minimumSpans: minimums,
            visibleCount: visibleCount,
            workingSpan: context.orientation == .horizontal ? context.workingFrame.width : context.workingFrame.height,
            gap: context.gaps,
            tolerance: 1 / displayScale(in: context.workspaceId)
        )
    }

    private func fillPage(
        _ page: [NiriProjectedColumn],
        anchor: Int?,
        context: NiriInteractionContext,
        workspace: NiriWorkspaceState
    ) {
        guard let targets = shrinkToFitTargets(page, resizedIndex: anchor, context: context) else { return }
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
