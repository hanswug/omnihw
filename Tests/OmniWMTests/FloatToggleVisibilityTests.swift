// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import CoreGraphics
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class FloatToggleVisibilityTests: XCTestCase {
    func testALiftedFloatIsSmallerCentredAndShowsTheTitleBarBehindIt() {
        for tile in [
            CGRect(x: 8, y: 66, width: 1694, height: 1000),
            CGRect(x: 859, y: 66, width: 843, height: 300),
            CGRect(x: -1061, y: 1120, width: 3824, height: 1312)
        ] {
            let lifted = WMController.liftedFloatFrame(from: tile)
            let share = WMController.liftedFloatShare
            XCTAssertEqual(lifted.width, (tile.width * share).rounded())
            XCTAssertEqual(lifted.height, (tile.height * share).rounded())
            XCTAssertEqual(lifted.midX, tile.midX, accuracy: 0.5)
            XCTAssertTrue(tile.contains(lifted), "\(lifted) in \(tile)")
            let topDrop = tile.maxY - lifted.maxY
            XCTAssertGreaterThanOrEqual(topDrop, WMController.liftedFloatTitleBarClearance)
            XCTAssertEqual(
                topDrop,
                max(((tile.height - lifted.height) / 2).rounded(), WMController.liftedFloatTitleBarClearance)
            )
        }
    }
}
