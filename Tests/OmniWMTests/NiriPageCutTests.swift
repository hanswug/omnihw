// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
@testable import OmniWM
import XCTest

final class NiriPageCutTests: XCTestCase {
    private let span: CGFloat = 1000
    private let gap: CGFloat = 10
    private var small: CGFloat {
        (span - 4 * gap) / 6
    }

    private func cut(_ minimums: [CGFloat], visibleCount: Int) -> NiriPageCut {
        NiriPageCut(minimumSpans: minimums, visibleCount: visibleCount, workingSpan: span, gap: gap)
    }

    private func everyVisibleCount(_ count: Int, of columns: Int) -> [Range<Int>] {
        stride(from: 0, to: columns, by: count).map { $0 ..< min($0 + count, columns) }
    }

    func testAnEmptyStripHasNoPages() {
        XCTAssertEqual(cut([], visibleCount: 3).pages, [])
    }

    func testFewerColumnsThanTheCountMakeOnePage() {
        let minimums = Array(repeating: small, count: 2)
        XCTAssertEqual(cut(minimums, visibleCount: 3).pages, [0 ..< minimums.count])
    }

    func testPagesAreCutFromTheFirstColumnInRunsOfTheCount() {
        for (visibleCount, columns) in [(3, 3), (3, 4), (3, 7), (2, 5)] {
            let minimums = Array(repeating: small, count: columns)
            XCTAssertEqual(
                cut(minimums, visibleCount: visibleCount).pages,
                everyVisibleCount(visibleCount, of: columns),
                "\(columns) columns, \(visibleCount) per page"
            )
        }
    }

    func testOnePerPageGivesEveryColumnItsOwnPage() {
        let minimums = Array(repeating: small, count: 4)
        XCTAssertEqual(cut(minimums, visibleCount: 1).pages, everyVisibleCount(1, of: minimums.count))
    }

    func testMinimumsThatDontFitEndAPageEarly() {
        let pair = (span - 3 * gap) / 2
        let minimums = [pair, pair, small, small, small]
        XCTAssertEqual(cut(minimums, visibleCount: 3).pages, [0 ..< 2, 2 ..< 5])
    }

    func testAColumnWiderThanTheSpanIsAPageOfItsOwn() {
        let wide = span
        let minimums = [small, wide, small, small]
        XCTAssertEqual(cut(minimums, visibleCount: 3).pages, [0 ..< 1, 1 ..< 2, 2 ..< 4])
    }

    func testTheToleranceAdmitsAColumnThatFitsWithinIt() {
        let tolerance: CGFloat = 0.5
        let pair = (span - 3 * gap) / 2 + tolerance / 2
        let strict = NiriPageCut(minimumSpans: [pair, pair], visibleCount: 3, workingSpan: span, gap: gap)
        let tolerant = NiriPageCut(
            minimumSpans: [pair, pair], visibleCount: 3, workingSpan: span, gap: gap, tolerance: tolerance
        )
        XCTAssertEqual(strict.pages, [0 ..< 1, 1 ..< 2])
        XCTAssertEqual(tolerant.pages, [0 ..< 2])
    }

    func testPageContainingFindsTheColumnsPage() {
        let minimums = Array(repeating: small, count: 7)
        let pages = cut(minimums, visibleCount: 3)
        for (index, page) in pages.pages.enumerated() {
            for column in page {
                XCTAssertEqual(pages.page(containing: column), index)
            }
        }
        XCTAssertNil(pages.page(containing: minimums.count))
    }
}
