// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

@testable import OmniWM
import XCTest

@MainActor
final class DimSheetPlanTests: XCTestCase {
    private let sheet: UInt32 = 900
    private let focused: UInt32 = 10
    private let other: UInt32 = 20
    private let third: UInt32 = 30

    func testASheetDirectlyBelowTheFrontmostFocusedWindowStaysPut() {
        let plan = DimSheets.plan(stack: [focused, sheet, other], target: focused, sheet: sheet, placedTarget: nil)
        XCTAssertEqual(plan, .init(raisesTarget: false, reordersSheet: false))
    }

    func testACoveredFocusedWindowIsRaisedOnceAndTheSheetMovesBelowIt() {
        let stack = [other, third, focused, sheet]
        XCTAssertEqual(
            DimSheets.plan(stack: stack, target: focused, sheet: sheet, placedTarget: nil),
            .init(raisesTarget: true, reordersSheet: false)
        )
        XCTAssertEqual(
            DimSheets.plan(stack: stack, target: focused, sheet: sheet, placedTarget: focused),
            .init(raisesTarget: false, reordersSheet: false)
        )
    }

    func testASheetElsewhereInTheStackIsReordered() {
        XCTAssertEqual(
            DimSheets.plan(stack: [focused, other, sheet], target: focused, sheet: sheet, placedTarget: nil),
            .init(raisesTarget: false, reordersSheet: true)
        )
        XCTAssertEqual(
            DimSheets.plan(stack: [sheet, focused, other], target: focused, sheet: sheet, placedTarget: nil),
            .init(raisesTarget: false, reordersSheet: true)
        )
        XCTAssertEqual(
            DimSheets.plan(stack: [focused, other], target: focused, sheet: sheet, placedTarget: nil),
            .init(raisesTarget: false, reordersSheet: true)
        )
    }

    func testAWindowClickedInFrontOfTheHandledFocusIsNotPushedBack() {
        let sheets = DimSheets()
        XCTAssertFalse(sheets.placement(stack: [focused, sheet, other], target: focused, sheet: sheet).raisesTarget)
        XCTAssertEqual(
            sheets.placement(stack: [other, focused, sheet], target: focused, sheet: sheet),
            .init(raisesTarget: false, reordersSheet: false)
        )
        XCTAssertEqual(
            sheets.placement(stack: [other, focused, sheet], target: other, sheet: sheet),
            .init(raisesTarget: false, reordersSheet: true)
        )
    }

    func testANewFocusCoveredByAnotherWindowIsRaisedOnce() {
        let sheets = DimSheets()
        _ = sheets.placement(stack: [focused, sheet, other], target: focused, sheet: sheet)
        XCTAssertTrue(sheets.placement(stack: [focused, sheet, other], target: other, sheet: sheet).raisesTarget)
        XCTAssertFalse(sheets.placement(stack: [third, other, sheet], target: other, sheet: sheet).raisesTarget)
    }

    func testAnActivationWhoseWindowIsNotKnownYetHoldsTheSheet() {
        XCTAssertTrue(DimSheets.holdsPlacement(for: .external(pid: 42, windowId: nil)))
        XCTAssertFalse(DimSheets.holdsPlacement(for: .external(pid: 42, windowId: Int(other))))
        XCTAssertFalse(DimSheets.holdsPlacement(for: .external(pid: nil, windowId: nil)))
        XCTAssertFalse(DimSheets.holdsPlacement(for: .managed(WindowToken(pid: 42, windowId: Int(focused)))))
        XCTAssertFalse(DimSheets.holdsPlacement(for: .none))
        XCTAssertFalse(DimSheets.holdsPlacement(for: .ownedSurface))
    }

    func testABarBehindItsWindowIsCovered() {
        let rail: UInt32 = 9
        XCTAssertTrue(DimSheets.isCovered(rail, by: focused, in: [focused, sheet, rail, other]))
        XCTAssertFalse(DimSheets.isCovered(rail, by: focused, in: [rail, focused, sheet, other]))
        XCTAssertFalse(DimSheets.isCovered(rail, by: focused, in: [focused, sheet, other]))
    }
}
