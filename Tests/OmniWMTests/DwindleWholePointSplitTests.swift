// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class DwindleWholePointSplitTests: XCTestCase {
    private let innerGap: CGFloat = 8

    private func writtenFrames(
        builtIn buildArea: CGRect,
        in area: CGRect,
        animationTime: TimeInterval? = nil
    ) -> [WindowToken: CGRect] {
        let engine = DwindleLayoutEngine()
        engine.settings.innerGap = innerGap
        let ws = WorkspaceDescriptor.ID()
        let tokens = (1 ... 3).map { WindowToken(pid: pid_t($0), windowId: $0) }
        for token in tokens {
            _ = engine.addWindow(token: token, to: ws, activeWindowFrame: nil)
            engine.setSelectedNode(engine.findNode(for: token, in: ws), in: ws)
            _ = engine.calculateLayout(for: ws, screen: buildArea)
        }
        let frames = engine.calculateLayout(for: ws, screen: area)
        let diff = DwindleLayoutHandler(controller: nil).layoutDiff(
            windows: tokens.map {
                LayoutWindowSnapshot(token: $0, constraints: .unconstrained, hiddenState: nil, layoutReason: .standard)
            },
            frames: frames,
            context: .init(
                engine: engine,
                workspaceId: ws,
                preferredHideSide: .left,
                canRestoreHiddenWorkspaceWindows: true,
                scale: 1,
                reassertHidden: false,
                pendingParkWindowIds: [],
                animationTime: animationTime
            )
        )
        return Dictionary(uniqueKeysWithValues: diff.frameChanges.map { ($0.token, $0.frame) })
    }

    private func assertWholePointsInside(_ frames: [WindowToken: CGRect], area: CGRect) {
        XCTAssertEqual(frames.count, 3)
        for frame in frames.values {
            for edge in [frame.minX, frame.minY, frame.maxX, frame.maxY] {
                XCTAssertEqual(edge, edge.rounded(), "edge \(edge) of \(frame)")
            }
            XCTAssertTrue(area.contains(frame), "\(frame) leaves \(area)")
        }
        XCTAssertEqual(frames.values.map(\.minX).min(), area.minX)
        XCTAssertEqual(frames.values.map(\.maxX).max(), area.maxX)
        XCTAssertEqual(frames.values.map(\.minY).min(), area.minY)
        XCTAssertEqual(frames.values.map(\.maxY).max(), area.maxY)
    }

    private func assertGapsBetweenNeighbours(_ frames: [WindowToken: CGRect]) {
        let sorted = frames.values.sorted { ($0.minX, $0.minY) < ($1.minX, $1.minY) }
        for (first, second) in zip(sorted, sorted.dropFirst()) {
            if first.minX == second.minX {
                XCTAssertEqual(second.minY - first.maxY, innerGap)
            } else {
                XCTAssertEqual(second.minX - first.maxX, innerGap)
            }
        }
    }

    func testStackedHalvesOfAnOddHeightStayInsideThePresetArea() {
        let display = CGRect(x: 0, y: 0, width: 3840, height: 2160)
        let presetTop: CGFloat = display.height / 3
        let reservedBottom: CGFloat = 59
        let fullArea = CGRect(
            x: display.minX, y: reservedBottom, width: display.width, height: display.height - reservedBottom
        )
        let area = CGRect(
            x: display.minX, y: reservedBottom, width: display.width, height: fullArea.height - presetTop
        )
        XCTAssertNotEqual(area.height.truncatingRemainder(dividingBy: 2), 0)
        let frames = writtenFrames(builtIn: fullArea, in: area)
        XCTAssertEqual(Set(frames.values.map(\.minX)).count, 2, "the right half is stacked")
        assertWholePointsInside(frames, area: area)
        assertGapsBetweenNeighbours(frames)
    }

    func testSideBySideHalvesOfAnOddWidthStayInsideThePresetArea() {
        let area = CGRect(x: 640, y: 59, width: 2561, height: 1380)
        let frames = writtenFrames(builtIn: area, in: area)
        assertWholePointsInside(frames, area: area)
        assertGapsBetweenNeighbours(frames)
    }
}
