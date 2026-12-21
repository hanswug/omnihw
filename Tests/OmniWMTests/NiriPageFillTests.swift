// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class NiriPageFillTests: XCTestCase {
    private let monitorFrame = CGRect(x: 0, y: 0, width: 3840, height: 2160)
    private let displayId: CGDirectDisplayID = 9_304
    private let gap: CGFloat = 8

    func testAColumnKeepsItsFittedWidthWhenItsCachedWidthIsRebuilt() {
        let column = NiriContainer()
        column.width = .proportion(0.5)
        let workingWidth: CGFloat = 1_000
        let fitted = workingWidth - 16
        column.fittedWidth = fitted
        column.cachedWidth = 0
        column.resolveAndCacheWidth(workingAreaWidth: workingWidth, gaps: 8)
        XCTAssertEqual(column.cachedWidth, fitted)
        column.fittedWidth = nil
        column.resolveAndCacheWidth(workingAreaWidth: workingWidth, gaps: 8)
        XCTAssertLessThan(column.cachedWidth, fitted)
    }

    func testEveryPageFillsTheWorkingAreaIncludingTheShortLastPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let pages = evenPages(columnCount: fixture.tokens.count, visibleCount: visibleCount)
        XCTAssertEqual(pages.count, 2)
        for page in pages {
            XCTAssertEqual(try fixture.filledSpan(of: page), try fixture.workingSpan(), accuracy: fixture.pixel)
        }
    }

    func testWithOneVisibleContainerEveryColumnFillsTheWorkingArea() throws {
        let fixture = try makeFixture(visibleCount: 1, windowCount: 3)
        for index in fixture.tokens.indices {
            XCTAssertEqual(
                try fixture.filledSpan(of: index ..< index + 1), try fixture.workingSpan(), accuracy: fixture.pixel
            )
        }
    }

    func testAfterAWindowChangeTheViewStartsAtTheFocusedColumnsPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let pageStart = try XCTUnwrap(try fixture.frames()[fixture.tokens[0]]).minX
        let focused = visibleCount
        for _ in 0 ..< focused {
            XCTAssertEqual(fixture.controller.commandHandler.performCommand(.focus(.right)), .executed)
            try fixture.settle()
        }

        try fixture.addWindow(id: 960)
        try fixture.settle()

        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let active = fixture.controller.workspaceManager.niriViewportState(for: fixture.workspaceId).activeColumnIndex
        XCTAssertEqual(active, focused)
        let firstOfPage = engine.columns(in: fixture.workspaceId)[active / visibleCount * visibleCount]
        let token = try XCTUnwrap(firstOfPage.windowNodes.first?.token)
        XCTAssertEqual(try XCTUnwrap(try fixture.frames()[token]).minX, pageStart, accuracy: fixture.pixel)
    }

    func testBalanceGivesTheColumnsOfEveryPageTheSameWidth() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        try fixture.focusColumn(visibleCount)

        fixture.controller.niriLayoutHandler.balanceSizes()
        try fixture.settle()

        let widths = engine.columns(in: fixture.workspaceId).map(\.settledWidth)
        for page in evenPages(columnCount: fixture.tokens.count, visibleCount: visibleCount) {
            let pageWidths = widths[page]
            let first = try XCTUnwrap(pageWidths.first)
            for width in pageWidths {
                XCTAssertEqual(width, first, accuracy: fixture.wholePoint)
            }
        }
    }

    func testTwoPassesInARowLeaveEveryWidthUnchanged() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 5)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let filled = engine.columns(in: fixture.workspaceId).map(\.settledWidth)
        try fixture.settle()
        try fixture.settle()
        XCTAssertEqual(engine.columns(in: fixture.workspaceId).map(\.settledWidth), filled)
    }

    func testOnceSettledOnlyTheCurrentPagesColumnsAreShown() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let firstPage = 0 ..< visibleCount
        XCTAssertEqual(try fixture.shownColumns(), Array(firstPage))

        try fixture.focusColumn(visibleCount)
        try fixture.addWindow(id: 960)
        try fixture.settle()

        let columnCount = try XCTUnwrap(fixture.controller.niriEngine).columns(in: fixture.workspaceId).count
        XCTAssertEqual(try fixture.shownColumns(), Array(visibleCount ..< columnCount))
    }

    func testAPageThatCannotFillLeavesAHoleRatherThanShowingTheNextPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let maximum = try fixture.workingSpan() / CGFloat(visibleCount + 1)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let firstPage = engine.columns(in: fixture.workspaceId).prefix(visibleCount)
        for token in firstPage.flatMap({ $0.windowNodes.map(\.token) }) {
            fixture.controller.workspaceManager.setCachedConstraints(
                WindowSizeConstraints(
                    minSize: CGSize(width: 1, height: 1), maxSize: CGSize(width: maximum, height: 0), isFixed: false
                ),
                for: token
            )
        }
        try fixture.settle()
        fixture.controller.niriLayoutHandler.balanceSizes()
        try fixture.settle()

        XCTAssertLessThan(try fixture.filledSpan(of: 0 ..< visibleCount), try fixture.workingSpan() - maximum / 2)
        XCTAssertEqual(try fixture.shownColumns(), Array(0 ..< visibleCount))
    }

    func testARuleWidthThatDoesNotFitBesideItsPageMatesOpensOnTheNextPageAndStaysThere() throws {
        let ruleSpan = 0.6
        let fixture = try makeFixture(visibleCount: 3, windowCount: 2, minimumFraction: 0.25)
        try fixture.focusColumn(1)
        let rule = try fixture.addWindow(id: 960, ruleSpan: ruleSpan)
        try fixture.settle()
        let ruleColumn = try fixture.columnIndex(of: rule)
        XCTAssertEqual(try fixture.pages(), [0 ..< ruleColumn, ruleColumn ..< ruleColumn + 1])

        try fixture.focusColumn(ruleColumn)
        try fixture.addWindow(id: 961)
        try fixture.settle()

        XCTAssertEqual(try fixture.columnIndex(of: rule), ruleColumn)
        XCTAssertEqual(try fixture.pages(), [0 ..< ruleColumn, ruleColumn ..< ruleColumn + 2])
        XCTAssertEqual(try fixture.shownColumns(), Array(ruleColumn ..< ruleColumn + 2))
        XCTAssertEqual(
            try fixture.width(ofColumn: ruleColumn), try fixture.proportionalSpan(ruleSpan), accuracy: fixture.pixel
        )
    }

    func testAResizedColumnKeepsItsWidthAndPushesTheOverflowPageByPage() throws {
        let visibleCount = 3
        let resizedSpan = 0.6
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 3 * visibleCount, minimumFraction: 0.25)
        let resized = visibleCount + 1
        XCTAssertEqual(try fixture.pages(), evenPages(columnCount: 3 * visibleCount, visibleCount: visibleCount))
        try fixture.focusColumn(resized)
        XCTAssertTrue(fixture.controller.niriLayoutHandler.setContainerPrimarySpan(.setProportion(resizedSpan * 100)))
        try fixture.settle()

        try fixture.addWindow(id: 960)
        try fixture.settle()

        let columnCount = 3 * visibleCount + 1
        XCTAssertEqual(
            try fixture.pages(),
            [
                0 ..< visibleCount,
                visibleCount ..< resized + 1,
                resized + 1 ..< resized + 1 + visibleCount,
                resized + 1 + visibleCount ..< columnCount
            ]
        )
        XCTAssertEqual(try fixture.shownColumns(), Array(visibleCount ..< resized + 1))
        XCTAssertEqual(
            try fixture.width(ofColumn: resized), try fixture.proportionalSpan(resizedSpan), accuracy: fixture.pixel
        )
    }

    func testMovingAColumnAcrossAPageEdgeRefillsBothPages() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount - 1)

        XCTAssertEqual(fixture.controller.commandHandler.performCommand(.moveColumn(.right)), .executed)
        try fixture.settle()

        let pages = try fixture.pages()
        XCTAssertEqual(pages, evenPages(columnCount: fixture.tokens.count, visibleCount: visibleCount))
        for page in pages {
            XCTAssertEqual(try fixture.filledSpan(of: page), try fixture.workingSpan(), accuracy: fixture.pixel)
        }
        XCTAssertEqual(try fixture.shownColumns(), Array(visibleCount ..< fixture.tokens.count))
    }

    func testBalanceForgetsAChosenWidth() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 2 * visibleCount, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount)
        XCTAssertTrue(fixture.controller.niriLayoutHandler.setContainerPrimarySpan(.setProportion(60)))
        try fixture.settle()
        try fixture.addWindow(id: 960)
        try fixture.settle()
        let even = evenPages(columnCount: 2 * visibleCount + 1, visibleCount: visibleCount)
        XCTAssertNotEqual(try fixture.pages(), even)

        fixture.controller.niriLayoutHandler.balanceSizes()
        try fixture.settle()

        XCTAssertEqual(try fixture.pages(), even)
    }

    func testAVisibleContainersChangeRecutsAndFillsEveryPageAndKeepsAChosenWidth() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 5, defaultSpan: nil)
        try fixture.focusColumn(0)
        XCTAssertTrue(fixture.controller.niriLayoutHandler.setContainerPrimarySpan(.setProportion(30)))
        try fixture.settle()
        let visibleCount = 2

        fixture.controller.settings.niri.visibleContainerCount = visibleCount
        fixture.controller.applyNiriVisibleContainerSettings()
        try fixture.settle()

        let pages = evenPages(columnCount: fixture.tokens.count, visibleCount: visibleCount)
        XCTAssertEqual(try fixture.pages(), pages)
        for page in pages {
            XCTAssertEqual(try fixture.filledSpan(of: page), try fixture.workingSpan(), accuracy: fixture.pixel)
        }
        XCTAssertEqual(try fixture.width(ofColumn: 0), try fixture.proportionalSpan(0.3), accuracy: fixture.wholePoint)
    }

    func testALearnedMinimumRecutsThePages() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: visibleCount)
        XCTAssertEqual(try fixture.pages(), [0 ..< visibleCount])
        let minimum = try fixture.workingSpan() * 0.4
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        for column in engine.columns(in: fixture.workspaceId) {
            for window in column.windowNodes {
                fixture.controller.workspaceManager.setCachedConstraints(
                    WindowSizeConstraints(
                        minSize: CGSize(width: minimum, height: 1), maxSize: .zero, isFixed: false
                    ),
                    for: window.token
                )
            }
        }
        try fixture.settle()
        try fixture.settle()

        let pages = try fixture.pages()
        XCTAssertEqual(pages, [0 ..< 2, 2 ..< visibleCount])
        for page in pages {
            XCTAssertEqual(try fixture.filledSpan(of: page), try fixture.workingSpan(), accuracy: fixture.pixel)
        }
    }

    func testAHiddenAppsWindowTakesNoPageSlot() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: visibleCount + 1)
        XCTAssertEqual(try fixture.pages().count, 2)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let hiddenColumn = 1
        let hidden = try XCTUnwrap(engine.columns(in: fixture.workspaceId)[hiddenColumn].windowNodes.first).token

        fixture.controller.workspaceManager.setAppHidden(true, pid: hidden.pid, source: .ax)
        try fixture.settle()

        let visible = engine.columns(in: fixture.workspaceId).indices.filter { $0 != hiddenColumn }
        XCTAssertEqual(try fixture.pages(), [0 ..< visible.count])
        XCTAssertEqual(try fixture.shownColumns().filter { $0 != hiddenColumn }, visible)
        let innerGap = fixture.controller.shownNiriGeometry(on: fixture.monitor).innerGap
        let filled = visible.map { engine.columns(in: fixture.workspaceId)[$0].settledWidth }.reduce(0, +)
            + CGFloat(visible.count + 1) * innerGap
        XCTAssertEqual(filled, try fixture.workingSpan(), accuracy: fixture.pixel)
    }

    func testAPortraitDisplayPagesVertically() throws {
        let visibleCount = 2
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 3, portrait: true)
        let pages = evenPages(columnCount: fixture.tokens.count, visibleCount: visibleCount)
        XCTAssertEqual(try fixture.pages(), pages)
        for page in pages {
            XCTAssertEqual(try fixture.filledSpan(of: page), try fixture.workingSpan(), accuracy: fixture.pixel)
        }
        XCTAssertEqual(try fixture.shownColumns(), Array(pages[0]))
    }

    func testFocusWithinAPageNeverMovesTheView() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let before = try fixture.frames()
        for _ in 1 ..< visibleCount {
            try fixture.focus(.right)
            XCTAssertEqual(try fixture.frames(), before)
            XCTAssertEqual(try fixture.shownColumns(), Array(0 ..< visibleCount))
        }
    }

    func testFocusAcrossAPageEdgeShowsExactlyTheTargetPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let pageStart = try fixture.leadingEdge(ofColumn: 0)
        let widths = try fixture.widths()
        for _ in 0 ..< visibleCount {
            try fixture.focus(.right)
        }
        XCTAssertEqual(try fixture.shownColumns(), Array(visibleCount ..< fixture.tokens.count))
        XCTAssertEqual(try fixture.leadingEdge(ofColumn: visibleCount), pageStart, accuracy: fixture.pixel)

        try fixture.focus(.left)

        XCTAssertEqual(try fixture.shownColumns(), Array(0 ..< visibleCount))
        XCTAssertEqual(try fixture.leadingEdge(ofColumn: 0), pageStart, accuracy: fixture.pixel)
        XCTAssertEqual(try fixture.widths(), widths)
    }

    func testFocusAcrossAPageEdgeSkipsAHiddenAppsWindow() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 6)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let hiddenColumn = 1
        let hidden = try XCTUnwrap(engine.columns(in: fixture.workspaceId)[hiddenColumn].windowNodes.first).token
        fixture.controller.workspaceManager.setAppHidden(true, pid: hidden.pid, source: .ax)
        try fixture.settle()
        let visible = engine.columns(in: fixture.workspaceId).indices.filter { $0 != hiddenColumn }
        let pageStart = try fixture.leadingEdge(ofColumn: visible[0])

        for _ in 0 ..< visibleCount {
            try fixture.focus(.right)
        }

        let secondPage = Array(visible[visibleCount...])
        XCTAssertEqual(try fixture.shownColumns().filter { $0 != hiddenColumn }, secondPage)
        XCTAssertEqual(try fixture.leadingEdge(ofColumn: secondPage[0]), pageStart, accuracy: fixture.pixel)
    }

    func testOneSwipeMovesOnePageWhateverItsSpeed() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 3 * visibleCount)
        let pageStart = try fixture.leadingEdge(ofColumn: 0)
        let span = try fixture.workingSpan()

        try fixture.swipe(by: span / 20)
        XCTAssertEqual(try fixture.shownColumns(), Array(0 ..< visibleCount))
        XCTAssertEqual(try fixture.leadingEdge(ofColumn: 0), pageStart, accuracy: fixture.pixel)

        try fixture.swipe(by: 3 * span)
        XCTAssertEqual(try fixture.shownColumns(), Array(visibleCount ..< 2 * visibleCount))
        XCTAssertEqual(try fixture.leadingEdge(ofColumn: visibleCount), pageStart, accuracy: fixture.pixel)

        try fixture.swipe(by: -3 * span)
        XCTAssertEqual(try fixture.shownColumns(), Array(0 ..< visibleCount))
        XCTAssertEqual(try fixture.leadingEdge(ofColumn: 0), pageStart, accuracy: fixture.pixel)
    }

    func testCentringCommandsLeaveTheViewOnItsPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 5)
        let before = try fixture.frames()

        for alignment in [ColumnAlignment.left, .center, .right] {
            _ = fixture.controller.niriLayoutHandler.alignColumn(alignment)
            try fixture.settle()
            XCTAssertEqual(try fixture.frames(), before, "\(alignment)")
        }

        fixture.controller.niriLayoutHandler.centerVisibleColumns()
        try fixture.settle()
        XCTAssertEqual(try fixture.frames(), before)
        XCTAssertEqual(try fixture.shownColumns(), Array(0 ..< visibleCount))
    }

    func testALoneColumnSetNarrowerPullsTheNextColumnInAndThePageFills() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 3, minimumFraction: 0.3)
        try fixture.focusColumn(0)
        XCTAssertTrue(fixture.controller.niriLayoutHandler.setContainerPrimarySpan(.setProportion(100)))
        try fixture.settle()
        XCTAssertEqual(try fixture.pages(), [0 ..< 1, 1 ..< 3])

        XCTAssertTrue(fixture.controller.niriLayoutHandler.setContainerPrimarySpan(.setProportion(40)))
        try fixture.settle()

        XCTAssertEqual(try fixture.pages(), [0 ..< 2, 2 ..< 3])
        XCTAssertEqual(try fixture.shownColumns(), [0, 1])
        XCTAssertEqual(try fixture.width(ofColumn: 0), try fixture.proportionalSpan(0.4), accuracy: fixture.wholePoint)
        XCTAssertEqual(try fixture.filledSpan(of: 0 ..< 2), try fixture.workingSpan(), accuracy: fixture.pixel)
    }

    func testSizingPastThePageMovesTheSqueezedPageMateOnAtOnce() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 3, minimumFraction: 0.3)
        try fixture.focusColumn(1)

        XCTAssertTrue(fixture.controller.niriLayoutHandler.setContainerPrimarySpan(.setProportion(60)))
        try fixture.settle()

        XCTAssertEqual(try fixture.pages(), [0 ..< 2, 2 ..< 3])
        XCTAssertEqual(try fixture.shownColumns(), [0, 1])
        XCTAssertEqual(try fixture.width(ofColumn: 1), try fixture.proportionalSpan(0.6), accuracy: fixture.pixel)
        XCTAssertEqual(try fixture.filledSpan(of: 0 ..< 2), try fixture.workingSpan(), accuracy: fixture.pixel)
    }

    func testTheWindowWidthCommandFollowsThePageRule() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 3, minimumFraction: 0.3)
        try fixture.focusColumn(1)

        XCTAssertTrue(fixture.controller.niriLayoutHandler.setWindowPrimarySpan(.setProportion(60)))
        try fixture.settle()

        XCTAssertEqual(try fixture.shownColumns(), [0, 1])
        XCTAssertEqual(try fixture.width(ofColumn: 1), try fixture.proportionalSpan(0.6), accuracy: fixture.pixel)
        XCTAssertEqual(try fixture.filledSpan(of: 0 ..< 2), try fixture.workingSpan(), accuracy: fixture.pixel)
    }

    func testAnEdgeDragRefitsThePageWhenItEnds() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 3, minimumFraction: 0.3)
        try fixture.focusColumn(1)
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        let column = engine.columns(in: fixture.workspaceId)[1]
        let window = try XCTUnwrap(column.windowNodes.first)
        let frame = try XCTUnwrap(try fixture.frames()[window.token])
        let start = CGPoint(x: frame.maxX, y: frame.midY)
        let drag = try fixture.proportionalSpan(0.6) - frame.width

        fixture.controller.workspaceManager.withEngineMutationScope(in: fixture.workspaceId) {
            XCTAssertTrue(engine.interactiveResizeBegin(
                windowId: window.id, edges: .right, startLocation: start, in: fixture.workspaceId,
                orientation: .horizontal
            ))
            XCTAssertTrue(engine.interactiveResizeUpdate(
                currentLocation: CGPoint(x: start.x + drag, y: start.y), monitorFrame: fixture.monitor.frame,
                gaps: LayoutGaps(horizontal: Double(self.gap), vertical: Double(self.gap))
            ))
        }
        let geometry = fixture.controller.shownNiriGeometry(on: fixture.monitor)
        fixture.controller.workspaceManager.withEngineMutationScope(in: fixture.workspaceId) {
            fixture.controller.workspaceManager.withNiriViewportState(for: fixture.workspaceId) { state in
                engine.interactiveResizeEnd(
                    motion: fixture.controller.motionPolicy.snapshot(), state: &state,
                    workingFrame: geometry.workingFrame, gaps: geometry.innerGap
                )
            }
        }
        try fixture.settle()

        XCTAssertEqual(try fixture.shownColumns(), [0, 1])
        XCTAssertEqual(try fixture.filledSpan(of: 0 ..< 2), try fixture.workingSpan(), accuracy: fixture.pixel)
    }

    func testACycleStepsThroughEveryPresetOnItsPageAndWraps() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 3)
        try fixture.focusColumn(1)
        let presets = fixture.controller.settings.niri.containerPrimarySpanPresets.sorted()
        let shown = try fixture.width(ofColumn: 1)
        let start = try XCTUnwrap(presets.firstIndex { try! fixture.proportionalSpan($0) > shown + fixture.pixel })
        var previous = shown
        for step in 0 ..< presets.count {
            XCTAssertTrue(fixture.controller.niriLayoutHandler.cycleContainerPrimarySpan(forward: true))
            try fixture.settle()
            let expected = try fixture.proportionalSpan(presets[(start + step) % presets.count])
            let width = try fixture.width(ofColumn: 1)
            XCTAssertEqual(width, expected, accuracy: fixture.wholePoint, "step \(step)")
            XCTAssertNotEqual(width, previous, accuracy: fixture.pixel, "step \(step)")
            XCTAssertEqual(try fixture.filledSpan(of: 0 ..< 3), try fixture.workingSpan(), accuracy: fixture.pixel)
            previous = width
        }
    }

    func testACycleContinuesFromItsPresetAfterARecut() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 2)
        try fixture.focusColumn(1)
        let presets = fixture.controller.settings.niri.containerPrimarySpanPresets.sorted()
        XCTAssertTrue(fixture.controller.niriLayoutHandler.cycleContainerPrimarySpan(forward: true))
        try fixture.settle()
        let first = try fixture.width(ofColumn: 1)
        let index = try XCTUnwrap(
            presets
                .firstIndex { abs(try! fixture.proportionalSpan($0) - first) <= fixture.wholePoint }
        )

        try fixture.addWindow(id: 960)
        try fixture.settle()
        XCTAssertEqual(try fixture.width(ofColumn: 1), first, accuracy: fixture.pixel)
        XCTAssertTrue(fixture.controller.niriLayoutHandler.cycleContainerPrimarySpan(forward: true))
        try fixture.settle()

        let next = try fixture.proportionalSpan(presets[(index + 1) % presets.count])
        XCTAssertEqual(try fixture.width(ofColumn: 1), next, accuracy: fixture.wholePoint)
    }

    func testARuleMinimumWiderThanTheAreaIsClampedToTheArea() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 2)
        let working = try fixture.workingSpan()
        try fixture.focusColumn(1)
        let wide = try fixture.addWindow(id: 970, ruleMinimum: working * 1.5)
        try fixture.settle()
        let column = try fixture.columnIndex(of: wide)

        XCTAssertEqual(try fixture.pages(), [0 ..< column, column ..< column + 1])
        XCTAssertEqual(try fixture.width(ofColumn: column), working - 2 * fixture.innerGap(), accuracy: fixture.pixel)
    }

    func testAnAppMinimumWiderThanTheAreaKeepsAPageOfItsOwn() throws {
        let fixture = try makeFixture(visibleCount: 3, windowCount: 3)
        let working = try fixture.workingSpan()
        try fixture.setLearnedMinimum(working * 1.5, forColumn: 1)
        try fixture.settle()
        try fixture.settle()

        XCTAssertEqual(try fixture.pages(), [0 ..< 1, 1 ..< 2, 2 ..< 3])
        XCTAssertGreaterThanOrEqual(try fixture.width(ofColumn: 1), working * 1.5 - fixture.pixel)
    }

    func testAColumnSqueezedBelowTheWidthFloorMovesToTheNextPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: visibleCount)
        let working = try fixture.workingSpan()
        let floor = widthFloor(working: working, gap: fixture.innerGap(), visibleCount: visibleCount)
        let leftover = floor / 2
        let wide = (working - leftover - CGFloat(visibleCount + 1) * fixture.innerGap()) / 2
        try fixture.setLearnedMinimum(wide, forColumn: 0)
        try fixture.setLearnedMinimum(wide, forColumn: 1)
        try fixture.settle()
        try fixture.settle()

        XCTAssertEqual(try fixture.pages(), [0 ..< 2, 2 ..< visibleCount])
        let widths = try fixture.widths()
        try fixture.settle()
        XCTAssertEqual(try fixture.widths(), widths)
        XCTAssertEqual(try fixture.pages(), [0 ..< 2, 2 ..< visibleCount])
    }

    func testAColumnAboveTheWidthFloorStaysOnItsPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: visibleCount)
        let working = try fixture.workingSpan()
        let floor = widthFloor(working: working, gap: fixture.innerGap(), visibleCount: visibleCount)
        let leftover = floor * 2
        let wide = (working - leftover - CGFloat(visibleCount + 1) * fixture.innerGap()) / 2
        try fixture.setLearnedMinimum(wide, forColumn: 0)
        try fixture.setLearnedMinimum(wide, forColumn: 1)
        try fixture.settle()
        try fixture.settle()

        XCTAssertEqual(try fixture.pages(), [0 ..< visibleCount])
        XCTAssertGreaterThanOrEqual(try fixture.width(ofColumn: 2), floor - fixture.pixel)
    }

    func testAChosenWidthBelowTheFloorStaysChosen() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 1)
        let working = try fixture.workingSpan()
        let floor = widthFloor(working: working, gap: fixture.innerGap(), visibleCount: visibleCount)
        let span = 0.06
        XCTAssertLessThan(try fixture.proportionalSpan(span), floor)
        try fixture.focusColumn(0)
        let chosen = try fixture.addWindow(id: 971, ruleSpan: span)
        try fixture.settle()

        let column = try fixture.columnIndex(of: chosen)
        XCTAssertEqual(try fixture.pages(), [0 ..< column + 1])
        XCTAssertEqual(
            try fixture.width(ofColumn: column), try fixture.proportionalSpan(span), accuracy: fixture.wholePoint
        )
    }

    private func widthFloor(working: CGFloat, gap: CGFloat, visibleCount: Int) -> CGFloat {
        (working - CGFloat(visibleCount + 1) * gap) / CGFloat(visibleCount) / 4
    }

    func evenPages(columnCount: Int, visibleCount: Int) -> [Range<Int>] {
        stride(from: 0, to: columnCount, by: visibleCount).map { $0 ..< min($0 + visibleCount, columnCount) }
    }

    func makeFixture(
        visibleCount: Int,
        windowCount: Int,
        minimumFraction: CGFloat? = nil,
        defaultSpan: Double? = 0.4,
        portrait: Bool = false
    ) throws -> PageFillFixture {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMNiriPageFillTests-\(UUID().uuidString)", isDirectory: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let settings = SettingsStore(
            persistence: SettingsFilePersistence(
                directory: root.appendingPathComponent("config", isDirectory: true),
                startWatching: false,
                deferSaves: false
            ),
            runtimeState: RuntimeStateStore(
                directory: root.appendingPathComponent("state", isDirectory: true),
                deferSaves: false
            ),
            autosaveEnabled: false
        )
        settings.borders.focusFeedback = .off
        settings.workspaceBar.enabled = false
        settings.gaps.size = Double(gap)
        settings.niri.visibleContainerCount = visibleCount
        settings.niri.fitToVisibleContainerCount = true
        settings.niri.shrinkToFit = true
        settings.niri.defaultContainerPrimarySpan = defaultSpan
        let frame = portrait ? CGRect(x: 0, y: 0, width: monitorFrame.height, height: monitorFrame.width) : monitorFrame
        let monitor = Monitor(
            id: .init(displayId: displayId), displayId: displayId, frame: frame, visibleFrame: frame,
            hasNotch: false, name: "Page Fill"
        )
        let orientation: Monitor.Orientation = portrait ? .vertical : .horizontal
        settings.monitors.updateOrientationSettings(
            MonitorOrientationSettings(
                monitorName: monitor.name, monitorDisplayId: monitor.displayId, orientation: orientation
            ),
            for: monitor
        )
        settings.workspaces.configurations = [
            WorkspaceConfiguration(
                name: "1", monitorAssignment: .specificDisplay(OutputId(from: monitor)), layoutType: .niri
            )
        ]
        let controller = WMController(settings: settings)
        controller.motionPolicy.animationsEnabled = false
        controller.setGapSize(gap, publishChange: false)
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        controller.workspaceManager.applySettings()
        controller.applyPersistedSettings(settings, startServices: false)
        controller.syncMonitorsToNiriEngine()
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(named: "1"))
        XCTAssertTrue(controller.workspaceManager.setActiveWorkspace(workspaceId, on: monitor.id))
        let fixture = PageFillFixture(controller: controller, workspaceId: workspaceId, monitor: monitor)
        fixture.orientation = orientation
        if let minimumFraction {
            fixture.minimumWidth = try fixture.workingSpan() * minimumFraction
        }
        for index in 0 ..< windowCount {
            try fixture.addWindow(id: 950 + index)
        }
        try fixture.focusColumn(0)
        controller.niriLayoutHandler.balanceSizes()
        try fixture.settle()
        return fixture
    }
}

@MainActor
final class PageFillFixture {
    let controller: WMController
    let workspaceId: WorkspaceDescriptor.ID
    let monitor: Monitor
    var tokens: [WindowToken] = []
    var minimumWidth: CGFloat?
    var orientation: Monitor.Orientation = .horizontal

    init(controller: WMController, workspaceId: WorkspaceDescriptor.ID, monitor: Monitor) {
        self.controller = controller
        self.workspaceId = workspaceId
        self.monitor = monitor
    }

    var wholePoint: CGFloat {
        1
    }

    var pixel: CGFloat {
        1 / (controller.niriEngine?.displayScale(in: workspaceId) ?? 1)
    }

    @discardableResult
    func addWindow(id: Int, ruleSpan: Double? = nil, ruleMinimum: CGFloat? = nil) throws -> WindowToken {
        let token = controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid_t(id)), windowId: id),
            pid: pid_t(id),
            windowId: id,
            to: workspaceId,
            ruleEffects: ManagedWindowRuleEffects(
                minWidth: (ruleMinimum ?? minimumWidth).map(Double.init), minHeight: nil
            ),
            admissionHints: ManagedWindowAdmissionHints(initialNiriContainerPrimarySpan: ruleSpan)
        )
        tokens.append(token)
        _ = try frames()
        return token
    }

    func columnIndex(of token: WindowToken) throws -> Int {
        let columns = try XCTUnwrap(controller.niriEngine).columns(in: workspaceId)
        return try XCTUnwrap(columns.firstIndex { $0.windowNodes.contains { $0.token == token } })
    }

    func width(ofColumn index: Int) throws -> CGFloat {
        try XCTUnwrap(controller.niriEngine).columns(in: workspaceId)[index].settledWidth
    }

    func proportionalSpan(_ proportion: Double) throws -> CGFloat {
        let gap = controller.shownNiriGeometry(on: monitor).innerGap
        return (try workingSpan() - gap) * CGFloat(proportion) - gap
    }

    func pages() throws -> [Range<Int>] {
        let engine = try XCTUnwrap(controller.niriEngine)
        let geometry = controller.shownNiriGeometry(on: monitor)
        return engine.pageCut(
            engine.projectedColumns(in: workspaceId).filter { !$0.windows.isEmpty },
            visibleCount: engine.pageVisibleCount(in: workspaceId),
            geometry: NiriSizingGeometry(
                workingFrame: geometry.workingFrame, gaps: geometry.innerGap, orientation: orientation
            ),
            in: workspaceId
        ).pages
    }

    func focusColumn(_ index: Int) throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        let window = try XCTUnwrap(engine.columns(in: workspaceId)[index].windowNodes.first)
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: window.id, focusedToken: window.token, in: workspaceId, onMonitor: monitor.id
        )
        controller.workspaceManager.withNiriViewportState(for: workspaceId) { state in
            state.activeColumnIndex = index
            state.clearOffsetTransition()
        }
        try settle()
    }

    func settle() throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        _ = try frames()
        _ = engine.tickAllColumnAnimations(in: workspaceId, at: .infinity)
        _ = controller.workspaceManager.animationDriver.tick(in: workspaceId, at: .infinity)
        _ = try frames()
    }

    func focus(_ direction: Direction) throws {
        XCTAssertEqual(controller.commandHandler.performCommand(.focus(direction)), .executed)
        try settle()
    }

    func widths() throws -> [CGFloat] {
        try XCTUnwrap(controller.niriEngine).columns(in: workspaceId).map(\.settledWidth)
    }

    func leadingEdge(ofColumn index: Int) throws -> CGFloat {
        let column = try XCTUnwrap(controller.niriEngine).columns(in: workspaceId)[index]
        let token = try XCTUnwrap(column.windowNodes.first).token
        return try XCTUnwrap(try frames()[token]).minX
    }

    func swipe(by distance: CGFloat) throws {
        let engine = try XCTUnwrap(controller.niriEngine)
        let geometry = controller.shownNiriGeometry(on: monitor)
        let context = NiriInteractionContext(
            workspaceId: workspaceId, motion: controller.motionPolicy.snapshot(), workingFrame: geometry.workingFrame,
            gaps: geometry.innerGap, orientation: orientation
        )
        controller.workspaceManager.withEngineMutationScope(in: workspaceId) {
            controller.workspaceManager.withNiriViewportState(for: workspaceId) { state in
                let current = Double(state.viewOffset)
                _ = engine.endProjectedGesture(
                    state: &state, context: context, currentOffset: current,
                    projectedOffset: current + Double(distance)
                )
            }
        }
        try settle()
    }

    func shownColumns() throws -> [Int] {
        let columns = try XCTUnwrap(controller.niriEngine).columns(in: workspaceId)
        return columns.indices.filter { !columns[$0].isParked }
    }

    func setLearnedMinimum(_ width: CGFloat, forColumn index: Int) throws {
        let column = try XCTUnwrap(controller.niriEngine).columns(in: workspaceId)[index]
        for window in column.windowNodes {
            controller.workspaceManager.setCachedConstraints(
                WindowSizeConstraints(minSize: CGSize(width: width, height: 1), maxSize: .zero, isFixed: false),
                for: window.token
            )
        }
    }

    func innerGap() -> CGFloat {
        controller.shownNiriGeometry(on: monitor).innerGap
    }

    func workingSpan() throws -> CGFloat {
        let frame = controller.shownNiriGeometry(on: monitor).workingFrame
        return orientation == .horizontal ? frame.width : frame.height
    }

    func filledSpan(of page: Range<Int>) throws -> CGFloat {
        let engine = try XCTUnwrap(controller.niriEngine)
        let columns = engine.columns(in: workspaceId)[page]
        let innerGap = controller.shownNiriGeometry(on: monitor).innerGap
        return columns.map { $0[keyPath: orientation.settledSpanKeyPath] }.reduce(0, +)
            + CGFloat(columns.count + 1) * innerGap
    }

    func frames() throws -> [WindowToken: CGRect] {
        let plans = controller.workspaceManager.withBatchedLayoutBuild {
            controller.niriLayoutHandler.layoutWithNiriEngine(activeWorkspaces: [workspaceId])
        }
        let plan = try XCTUnwrap(plans.first { $0.workspaceId == workspaceId })
        let engine = try XCTUnwrap(controller.niriEngine)
        var result: [WindowToken: CGRect] = [:]
        for token in tokens {
            result[token] = plan.diff.frameChanges.first(where: { $0.token == token })?.frame
                ?? engine.findNode(for: token, in: workspaceId)?.renderedFrame
        }
        return result
    }
}
