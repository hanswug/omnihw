// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
@testable import OmniWM
import XCTest

@MainActor
extension NiriPageFillTests {
    func testUndoingAResizeRestoresThePagesAndTheNextFillKeepsThem() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 2 * visibleCount, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount)
        let before = try PageLayout(fixture)

        try perform(.sizing(.resizeContainerPrimarySpan(grow: true)), fixture)
        XCTAssertNotEqual(try PageLayout(fixture), before)
        try perform(.sizing(.undo), fixture)

        try assertLayout(fixture, equals: before)
        try fixture.addWindow(id: 970)
        try fixture.settle()
        XCTAssertEqual(
            try fixture.pages(),
            evenPages(columnCount: 2 * visibleCount + 1, visibleCount: visibleCount)
        )
    }

    func testRedoingAResizeBringsTheChosenWidthBack() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 2 * visibleCount, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount)
        try perform(.sizing(.setContainerPrimarySpan(.setProportion(60))), fixture)
        let resized = try PageLayout(fixture)

        try perform(.sizing(.undo), fixture)
        try perform(.sizing(.redo), fixture)

        try assertLayout(fixture, equals: resized)
        XCTAssertEqual(try fixture.width(ofColumn: visibleCount), try fixture.proportionalSpan(0.6), accuracy: 1)
    }

    func testUndoingACycleRestoresThePages() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 2 * visibleCount, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount + 1)
        let before = try PageLayout(fixture)

        try perform(.sizing(.cycleSizeForward), fixture)
        XCTAssertNotEqual(try PageLayout(fixture), before)
        try perform(.sizing(.undo), fixture)

        try assertLayout(fixture, equals: before)
    }

    func testUndoingAColumnMoveAcrossAPageEdgeRestoresTheOrderAndWidths() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 2 * visibleCount, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount - 1)
        let before = try PageLayout(fixture)

        try perform(.moveColumn(.right), fixture)
        XCTAssertNotEqual(try PageLayout(fixture), before)
        try perform(.sizing(.undo), fixture)

        try assertLayout(fixture, equals: before)
        XCTAssertEqual(try fixture.shownColumns(), Array(0 ..< visibleCount))
    }

    func testUndoingAConsumeRestoresTheColumnsAndTheirPages() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 2 * visibleCount, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount)
        let before = try PageLayout(fixture)

        try perform(.windowMovement(.consumeOrExpelLeft), fixture)
        XCTAssertEqual(try PageLayout(fixture).columns.count, before.columns.count - 1)
        try perform(.sizing(.undo), fixture)

        try assertLayout(fixture, equals: before)
    }

    func testUndoingAnExpelRestoresTheStackAndItsPage() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 2 * visibleCount, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount)
        try perform(.windowMovement(.consumeOrExpelLeft), fixture)
        let stacked = try PageLayout(fixture)

        try perform(.windowMovement(.consumeOrExpelRight), fixture)
        XCTAssertEqual(try PageLayout(fixture).columns.count, stacked.columns.count + 1)
        try perform(.sizing(.undo), fixture)

        try assertLayout(fixture, equals: stacked)
    }

    func testUndoingATabToggleRestoresTheColumn() throws {
        let visibleCount = 3
        let fixture = try makeFixture(visibleCount: visibleCount, windowCount: 2 * visibleCount, minimumFraction: 0.25)
        try fixture.focusColumn(visibleCount)
        try perform(.windowMovement(.consumeOrExpelLeft), fixture)
        let stacked = try PageLayout(fixture)

        try perform(.column(.toggleTabbed), fixture)
        XCTAssertTrue(try displayModes(fixture).contains(.tabbed))
        try perform(.sizing(.undo), fixture)

        try assertLayout(fixture, equals: stacked)
        XCTAssertEqual(try displayModes(fixture), stacked.columns.map { _ in ColumnDisplay.normal })
    }

    private func perform(_ command: HotkeyCommand, _ fixture: PageFillFixture) throws {
        XCTAssertEqual(fixture.controller.commandHandler.performCommand(command), .executed)
        try fixture.settle()
    }

    private func assertLayout(
        _ fixture: PageFillFixture, equals expected: PageLayout, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        for pass in 0 ..< 2 {
            let layout = try PageLayout(fixture)
            XCTAssertEqual(layout.columns, expected.columns, "pass \(pass)", file: file, line: line)
            XCTAssertEqual(layout.pages, expected.pages, "pass \(pass)", file: file, line: line)
            XCTAssertEqual(layout.widths.count, expected.widths.count, file: file, line: line)
            for (width, wanted) in zip(layout.widths, expected.widths) {
                XCTAssertEqual(width, wanted, accuracy: fixture.wholePoint, "pass \(pass)", file: file, line: line)
            }
            try fixture.settle()
        }
    }

    private func displayModes(_ fixture: PageFillFixture) throws -> [ColumnDisplay] {
        try XCTUnwrap(fixture.controller.niriEngine).columns(in: fixture.workspaceId).map(\.displayMode)
    }
}

@MainActor
private struct PageLayout: Equatable {
    let columns: [[WindowToken]]
    let widths: [CGFloat]
    let pages: [Range<Int>]

    init(_ fixture: PageFillFixture) throws {
        let engine = try XCTUnwrap(fixture.controller.niriEngine)
        columns = engine.columns(in: fixture.workspaceId).map { $0.windowNodes.map(\.token) }
        widths = try fixture.widths()
        pages = try fixture.pages()
    }
}
