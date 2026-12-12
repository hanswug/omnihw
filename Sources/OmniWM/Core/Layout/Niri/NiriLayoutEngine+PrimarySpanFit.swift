// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension NiriLayoutEngine {
    func beginManualPrimarySpanResize(
        _ column: NiriContainer,
        in workspaceId: WorkspaceDescriptor.ID,
        orientation: Monitor.Orientation
    ) {
        let workspace = ensureState(for: workspaceId)
        releaseShrinkToFit(column, in: workspace)
        switch orientation {
        case .horizontal:
            if let fittedWidth = column.fittedWidth {
                column.width = .fixed(column.settledWidth > 0 ? column.settledWidth : fittedWidth)
                column.presetWidthIdx = nil
                column.fittedWidth = nil
            }
        case .vertical:
            if let fittedHeight = column.fittedHeight {
                column.height = .fixed(column.cachedHeight > 0 ? column.cachedHeight : fittedHeight)
                column.fittedHeight = nil
            }
        }
    }

    func applyPrimarySpanFitWidth(
        _ target: CGFloat,
        fitted: Bool,
        to column: NiriContainer,
        in workspaceId: WorkspaceDescriptor.ID,
        motion: MotionSnapshot?
    ) {
        let wasFitted = column.fittedWidth != nil
        let changed = abs(column.settledWidth - target) > 0.0001
        let animated = changed && column.cachedWidth > 0 && motion?.animationsEnabled == true
        column.fittedWidth = fitted || (wasFitted && (animated || column.widthAnimation != nil)) ? target : nil
        guard changed else { return }
        column.animateWidthTo(
            newWidth: target,
            clock: animationClock,
            config: (motion ?? .disabled).scaled(windowMovementAnimationConfig),
            displayRefreshRate: displayRefreshRate(in: workspaceId),
            animated: animated
        )
    }

    func applyPrimarySpanFitHeight(
        _ target: CGFloat,
        fitted: Bool,
        to column: NiriContainer,
        in workspaceId: WorkspaceDescriptor.ID,
        motion: MotionSnapshot?
    ) {
        let wasFitted = column.fittedHeight != nil
        let changed = abs(column.settledHeight - target) > 0.0001
        let animated = changed && column.cachedHeight > 0 && motion?.animationsEnabled == true
        column.fittedHeight = fitted || (wasFitted && (animated || column.heightAnimation != nil)) ? target : nil
        guard changed else { return }
        column.animateHeightTo(
            newHeight: target,
            clock: animationClock,
            config: (motion ?? .disabled).scaled(windowMovementAnimationConfig),
            displayRefreshRate: displayRefreshRate(in: workspaceId),
            animated: animated
        )
    }
}

extension NiriLayoutEngine {
    func rawProjectedPrimarySpan(
        for projectedColumn: borrowing NiriProjectedColumn,
        workingFrame: CGRect,
        gap: CGFloat,
        orientation: Monitor.Orientation
    ) -> CGFloat {
        rawProjectedPrimarySpan(
            of: projectedColumn.column, windows: projectedColumn.windows.span,
            geometry: NiriSizingGeometry(workingFrame: workingFrame, gaps: gap, orientation: orientation)
        )
    }

    func rawProjectedPrimarySpan(
        of column: borrowing NiriContainer, windows: borrowing Span<NiriWindow>, geometry: NiriSizingGeometry
    ) -> CGFloat {
        let orientation = geometry.orientation
        let availableSpace = orientation == .horizontal ? geometry.workingFrame.width : geometry.workingFrame.height
        let gap = geometry.gaps
        let spec: ProportionalSize
        let isFull: Bool
        switch orientation {
        case .horizontal:
            spec = column.width
            isFull = column.isFullWidth
        case .vertical:
            spec = column.height
            isFull = column.isFullHeight
        }

        let effectiveSpec = isFull ? ProportionalSize.proportion(1) : spec
        let rawSpan: CGFloat = switch effectiveSpec {
        case let .proportion(proportion):
            (availableSpace - gap) * proportion - gap
        case let .fixed(fixed):
            fixed
        }

        return constrainedProjectedPrimarySpan(rawSpan, of: column, windows: windows, geometry: geometry)
    }

    func projectedPrimaryBounds(
        of windows: borrowing [NiriWindow], orientation: Monitor.Orientation, contentInset: CGFloat
    ) -> (min: CGFloat, max: CGFloat?) {
        projectedPrimaryBounds(of: windows.span, orientation: orientation, contentInset: contentInset)
    }

    private func projectedPrimaryBounds(
        of windows: borrowing Span<NiriWindow>,
        orientation: Monitor.Orientation,
        contentInset: CGFloat
    ) -> (min: CGFloat, max: CGFloat?) {
        var minimum: CGFloat = 1
        var maximum: CGFloat?
        for index in windows.indices {
            let constraints = windows[index].constraints.normalized()
            switch orientation {
            case .horizontal:
                if windows[index].deferredMinimumOrientation != .horizontal {
                    minimum = max(minimum, constraints.minSize.width)
                }
                if constraints.hasMaxWidth {
                    maximum = min(maximum ?? constraints.maxSize.width, constraints.maxSize.width)
                }
            case .vertical:
                if windows[index].deferredMinimumOrientation != .vertical {
                    minimum = max(minimum, constraints.minSize.height)
                }
                if constraints.hasMaxHeight {
                    maximum = min(maximum ?? constraints.maxSize.height, constraints.maxSize.height)
                }
            }
        }
        return (minimum + contentInset, maximum.map { max($0, minimum) + contentInset })
    }

    func constrainedProjectedPrimarySpan(
        _ span: CGFloat,
        for projectedColumn: borrowing NiriProjectedColumn,
        workingFrame: CGRect,
        gap: CGFloat,
        orientation: Monitor.Orientation
    ) -> CGFloat {
        constrainedProjectedPrimarySpan(
            span, of: projectedColumn.column, windows: projectedColumn.windows.span,
            geometry: NiriSizingGeometry(workingFrame: workingFrame, gaps: gap, orientation: orientation)
        )
    }

    private func constrainedProjectedPrimarySpan(
        _ span: CGFloat, of column: borrowing NiriContainer,
        windows: borrowing Span<NiriWindow>, geometry: NiriSizingGeometry
    ) -> CGFloat {
        let orientation = geometry.orientation
        let availableSpace = orientation == .horizontal ? geometry.workingFrame.width : geometry.workingFrame.height
        let contentInset = orientation == .horizontal && windows.count > 1 ? tabContentInset(for: column) : 0
        let bounds = projectedPrimaryBounds(of: windows, orientation: orientation, contentInset: contentInset)
        let clamped = NiriContainer.packedPrimarySpan(
            max(span, bounds.min),
            windows: windows,
            orientation: orientation,
            limit: availableSpace - geometry.gaps * 2,
            contentInset: contentInset
        )
        return bounds.max.map { min(clamped, $0) } ?? clamped
    }
}
