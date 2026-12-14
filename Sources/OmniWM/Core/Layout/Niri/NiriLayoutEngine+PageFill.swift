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

    func refillPageAfterRestore(context: NiriInteractionContext, state: inout ViewportState) {
        guard shrinkToFit else { return }
        pageFillIfRequested(context: context, projection: projectedColumns(in: context.workspaceId), state: &state)
    }

    func pageCut(
        _ columns: [NiriProjectedColumn],
        visibleCount: Int,
        geometry: NiriSizingGeometry,
        in workspaceId: WorkspaceDescriptor.ID
    ) -> NiriPageCut {
        let latest = states[workspaceId]?.latestChosenColumnId
        let frame = geometry.workingFrame
        let workingSpan = geometry.orientation == .horizontal ? frame.width : frame.height
        let floor = NiriPageCut.widthFloor(workingSpan: workingSpan, visibleCount: visibleCount, gap: geometry.gaps)
        let needed = columns.map { column in
            let chosen = column.column.keepsChosenPrimarySpan && column.column.id == latest
            let span = constrainedProjectedPrimarySpan(
                chosen
                    ? rawProjectedPrimarySpan(
                        for: column, workingFrame: geometry.workingFrame, gap: geometry.gaps,
                        orientation: geometry.orientation
                    ) : 0,
                for: column, workingFrame: geometry.workingFrame, gap: geometry.gaps, orientation: geometry.orientation
            )
            return chosen ? span : max(span, floor)
        }
        return NiriPageCut(
            minimumSpans: needed,
            visibleCount: visibleCount,
            workingSpan: workingSpan,
            gap: geometry.gaps,
            tolerance: 1 / displayScale(in: workspaceId)
        )
    }

    func alignViewportToPage(
        ofColumnAt target: Int,
        in projected: [NiriProjectedColumn],
        context: NiriInteractionContext,
        state: inout ViewportState,
        animationConfig: SpringConfig?
    ) -> Bool {
        guard let page = currentPage(
            of: projected, activeIndex: target, geometry: context.sizingGeometry, in: context.workspaceId
        ) else { return false }
        let containers = projected.map(\.column)
        let keyPath = context.orientation.settledSpanKeyPath
        let first = state.containerPosition(
            at: page.columns.lowerBound, containers: containers, gap: context.gaps, sizeKeyPath: keyPath
        )
        let active = state.containerPosition(
            at: state.activeColumnIndex, containers: containers, gap: context.gaps, sizeKeyPath: keyPath
        )
        state.animateToOffset(
            first - context.gaps - active, motion: context.motion, config: animationConfig,
            scale: displayScale(in: context.workspaceId)
        )
        return true
    }

    func snapToPage(
        _ projected: [NiriProjectedColumn],
        from previous: ViewportState,
        flick projectedOffset: Double,
        context: NiriInteractionContext,
        state: inout ViewportState
    ) {
        let start = projectedActiveColumnIndex(state: previous, columns: projected, in: context.workspaceId)
        let geometry = context.sizingGeometry
        guard let current = currentPage(of: projected, activeIndex: start, geometry: geometry, in: context.workspaceId)
        else { return }
        let containers = projected.map(\.column)
        let keyPath = context.orientation.settledSpanKeyPath
        let pageStart = previous.containerPosition(
            at: current.columns.lowerBound, containers: containers, gap: context.gaps, sizeKeyPath: keyPath
        ) - context.gaps
        let startPosition = previous.containerPosition(
            at: start, containers: containers, gap: context.gaps, sizeKeyPath: keyPath
        )
        let shift = startPosition + CGFloat(projectedOffset) - pageStart
        var target = start
        if shift > context.primarySpan / 2, current.columns.upperBound < projected.count {
            target = current.columns.upperBound
        } else if shift < -context.primarySpan / 2, current.columns.lowerBound > 0 {
            target = currentPage(
                of: projected, activeIndex: current.columns.lowerBound - 1, geometry: geometry, in: context.workspaceId
            )?.columns.lowerBound ?? current.columns.lowerBound - 1
        }
        state.retargetColumn(to: target, columns: containers, gap: context.gaps, orientation: context.orientation)
        _ = alignViewportToPage(
            ofColumnAt: target,
            in: projected,
            context: context,
            state: &state,
            animationConfig: nil
        )
    }

    func usesAutomaticContainerSpan(_ settings: ResolvedNiriSettings) -> Bool {
        shrinkToFit || settings.defaultContainerPrimarySpan == nil
    }

    func pageVisibleCount(in workspaceId: WorkspaceDescriptor.ID) -> Int {
        let monitor = states[workspaceId]?.attachedMonitorId.flatMap { monitors[$0] }
        guard monitor?.containsWorkspace(workspaceId) == true else { return visibleContainerCount }
        return monitor?.visibleContainerCount(for: workspaceId) ?? visibleContainerCount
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
        let latest = page.count > 1 ? page.firstIndex {
            $0.column.keepsChosenPrimarySpan && $0.column.id == workspace.latestChosenColumnId
        } : nil
        guard let fitted = keepingChosenSpans(page, { $0.keepsChosenPrimarySpan }, context: context)
            ?? shrinkToFitTargets(page, resizedIndex: latest, context: context)
        else { return }
        let targets = Self.wholePointTargets(fitted, fillers: page.indices.filter {
            !page[$0].column.keepsChosenPrimarySpan && $0 != latest
        })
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

    static func wholePointTargets(_ targets: [CGFloat], fillers: [Int]) -> [CGFloat] {
        var whole = targets.map { $0.rounded(.down) }
        var leftover = targets.reduce(0, +) - whole.reduce(0, +)
        let receivers = (fillers.isEmpty ? Array(targets.indices) : fillers).reversed()
        while leftover >= 1 {
            for index in receivers where leftover >= 1 {
                whole[index] += 1
                leftover -= 1
            }
        }
        if leftover > 0, let last = receivers.first { whole[last] += leftover }
        return whole
    }

    private func keepingChosenSpans(
        _ page: [NiriProjectedColumn], _ keeps: (NiriContainer) -> Bool, context: NiriInteractionContext
    ) -> [CGFloat]? {
        let chosen = page.indices.filter { keeps(page[$0].column) }
        guard !chosen.isEmpty, chosen.count < page.count else { return nil }
        let constrained = { (span: CGFloat, index: Int) -> CGFloat in
            self.constrainedProjectedPrimarySpan(
                span, for: page[index], workingFrame: context.workingFrame, gap: context.gaps,
                orientation: context.orientation
            )
        }
        let raw = page.map {
            rawProjectedPrimarySpan(
                for: $0, workingFrame: context.workingFrame, gap: context.gaps, orientation: context.orientation
            )
        }
        let available = context.primarySpan - CGFloat(page.count + 1) * context.gaps
        var targets = raw
        var budget = available
        for index in chosen {
            targets[index] = constrained(raw[index], index)
            budget -= targets[index]
        }
        let others = page.indices.filter { !chosen.contains($0) }
        guard Self.shareProportionally(others, raw: raw, budget: budget, into: &targets, constrained: constrained),
              targets.reduce(0, +) <= available + available.ulp * CGFloat(page.count * 4)
        else { return nil }
        return targets
    }

    func keepChosenPrimarySpan(of column: NiriContainer, in workspaceId: WorkspaceDescriptor.ID) {
        column.keepsChosenPrimarySpan = true
        ensureState(for: workspaceId).latestChosenColumnId = column.id
    }

    func noteChosenOpeningSpan(_ token: WindowToken) {
        chosenOpeningWindows.insert(token)
    }

    func keepChosenOpeningSpans(in workspaceId: WorkspaceDescriptor.ID) {
        assertSanctionedMutation()
        guard !chosenOpeningWindows.isEmpty else { return }
        for token in chosenOpeningWindows {
            guard let column = findNode(for: token, in: workspaceId)?.parent as? NiriContainer,
                  column.windowNodes.count == 1
            else { continue }
            keepChosenPrimarySpan(of: column, in: workspaceId)
        }
        chosenOpeningWindows.removeAll()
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
