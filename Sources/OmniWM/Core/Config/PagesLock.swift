// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

enum PagesLock {
    static let centerFocusedColumn = CenterFocusedColumn.never
    static let alwaysCenterSingleColumn = false
    static let singleWindowFit = SingleWindowFit.fullScreen
    static let edgeOverscroll = NiriEdgeOverscroll.disabled
    static let shrinkToFit = true
    static let keepsSizesOnSettingsChange = false
    static let clickFocusWithoutScrolling = false
    static let minimumVisibleContainerCount = 1

    static func visibleContainerCount(_ count: Int) -> Int {
        max(minimumVisibleContainerCount, count)
    }
}

extension ResolvedNiriSettings {
    func lockedForPages() -> ResolvedNiriSettings {
        ResolvedNiriSettings(
            visibleContainerCount: PagesLock.visibleContainerCount(visibleContainerCount),
            defaultContainerPrimarySpan: defaultContainerPrimarySpan,
            centerFocusedColumn: PagesLock.centerFocusedColumn,
            alwaysCenterSingleColumn: PagesLock.alwaysCenterSingleColumn,
            singleWindowFit: PagesLock.singleWindowFit,
            infiniteLoop: infiniteLoop,
            edgeOverscroll: PagesLock.edgeOverscroll,
            edgePeekShare: nil,
            fitsVisibleContainerCount: true,
            opensNewWindowsAtAppWidth: opensNewWindowsAtAppWidth
        )
    }
}

extension NiriStripPolicies {
    func lockedForPages() -> NiriStripPolicies {
        var locked = self
        locked.fitsVisibleContainerCount = true
        locked.keepsStripEndsOnScreen = false
        locked.keepsSizeOnUnstack = false
        locked.keepsSizesOnDisplayMove = false
        return locked
    }
}

extension ResolvedDwindleSettings {
    func lockedForPages() -> ResolvedDwindleSettings {
        ResolvedDwindleSettings(
            smartSplit: smartSplit,
            defaultSplitRatio: defaultSplitRatio,
            splitWidthMultiplier: splitWidthMultiplier,
            singleWindowFit: PagesLock.singleWindowFit,
            useGlobalGaps: useGlobalGaps,
            innerGap: innerGap
        )
    }
}
