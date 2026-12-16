// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

@testable import OmniWM
import XCTest

final class DimSheetPlanTests: XCTestCase {
    private let sheet: UInt32 = 900
    private let focused: UInt32 = 10
    private let other: UInt32 = 20
    private let third: UInt32 = 30

    func testASheetDirectlyBelowTheFrontmostFocusedWindowStaysPut() {
        let plan = DimSheets.plan(stack: [focused, sheet, other], target: focused, sheet: sheet, raisedTarget: nil)
        XCTAssertEqual(plan, .init(raisesTarget: false, reordersSheet: false))
    }

    func testACoveredFocusedWindowIsRaisedOnceAndTheSheetMovesBelowIt() {
        let stack = [other, third, focused, sheet]
        XCTAssertEqual(
            DimSheets.plan(stack: stack, target: focused, sheet: sheet, raisedTarget: nil),
            .init(raisesTarget: true, reordersSheet: false)
        )
        XCTAssertEqual(
            DimSheets.plan(stack: stack, target: focused, sheet: sheet, raisedTarget: focused),
            .init(raisesTarget: false, reordersSheet: false)
        )
    }

    func testASheetElsewhereInTheStackIsReordered() {
        XCTAssertEqual(
            DimSheets.plan(stack: [focused, other, sheet], target: focused, sheet: sheet, raisedTarget: nil),
            .init(raisesTarget: false, reordersSheet: true)
        )
        XCTAssertEqual(
            DimSheets.plan(stack: [sheet, focused, other], target: focused, sheet: sheet, raisedTarget: nil),
            .init(raisesTarget: false, reordersSheet: true)
        )
        XCTAssertEqual(
            DimSheets.plan(stack: [focused, other], target: focused, sheet: sheet, raisedTarget: nil),
            .init(raisesTarget: false, reordersSheet: true)
        )
    }
}
