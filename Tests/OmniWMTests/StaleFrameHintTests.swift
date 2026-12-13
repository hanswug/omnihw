// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class StaleFrameHintTests: XCTestCase {
    private let pid = getpid()
    private let confirmed = CGRect(x: 100, y: 120, width: 1_900, height: 1_070)
    private let tall = CGRect(x: 100, y: 120, width: 1_900, height: 2_100)
    private let medium = CGRect(x: 700, y: 120, width: 1_270, height: 1_430)

    private func makeWindow(_ windowId: Int) -> AXWindowRef {
        AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: windowId)
    }

    func testRequestAfterAConfirmationKeepsTheConfirmedFrameAsHint() throws {
        let ledger = AXFrameApplicationLedger()
        let window = makeWindow(468_101)
        ledger.confirmFrameWrite(for: window.windowId, frame: confirmed)

        let request = try XCTUnwrap(WindowAdmissionTestSupport.frameRequest(
            ledger, pid: pid, window: window, frame: tall
        ))

        XCTAssertEqual(request.currentFrameHint, confirmed)
    }

    func testRequestThatSupersedesAPendingWriteCarriesNoHint() throws {
        let ledger = AXFrameApplicationLedger()
        let window = makeWindow(468_102)
        ledger.confirmFrameWrite(for: window.windowId, frame: confirmed)
        _ = try XCTUnwrap(WindowAdmissionTestSupport.frameRequest(
            ledger, pid: pid, window: window, frame: tall
        ))

        let superseding = try XCTUnwrap(WindowAdmissionTestSupport.frameRequest(
            ledger, pid: pid, window: window, frame: medium
        ))

        XCTAssertNil(superseding.currentFrameHint)
        XCTAssertEqual(
            AXWindowService.frameWriteOrder(currentFrame: tall, targetFrame: medium),
            .sizeThenPosition
        )
        XCTAssertEqual(
            AXWindowService.frameWriteOrder(currentFrame: confirmed, targetFrame: medium),
            .positionThenSize
        )
    }

    func testRetryAfterAMismatchCarriesNoHint() throws {
        let ledger = AXFrameApplicationLedger()
        let window = makeWindow(468_103)
        ledger.confirmFrameWrite(for: window.windowId, frame: confirmed)
        let request = try XCTUnwrap(WindowAdmissionTestSupport.frameRequest(
            ledger, pid: pid, window: window, frame: medium
        ))
        let clamped = CGRect(
            x: medium.minX,
            y: medium.minY - 70,
            width: medium.width,
            height: medium.height + 70
        )

        let outcome = ledger.handleFrameApplyResults([
            WindowAdmissionTestSupport.verificationMismatchFrameResult(request: request, observed: clamped)
        ])
        let retry = try XCTUnwrap(WindowAdmissionTestSupport.frameRequest(
            ledger, pid: pid, window: window, frame: medium, isRetry: true
        ))

        XCTAssertEqual(outcome.retries.count, 1)
        XCTAssertNil(retry.currentFrameHint)
    }

    func testConfirmationRestoresTheHint() throws {
        let ledger = AXFrameApplicationLedger()
        let window = makeWindow(468_104)
        ledger.confirmFrameWrite(for: window.windowId, frame: confirmed)
        _ = try XCTUnwrap(WindowAdmissionTestSupport.frameRequest(
            ledger, pid: pid, window: window, frame: tall
        ))
        let superseding = try XCTUnwrap(WindowAdmissionTestSupport.frameRequest(
            ledger, pid: pid, window: window, frame: medium
        ))

        _ = ledger.handleFrameApplyResults([
            WindowAdmissionTestSupport.successfulFrameResult(request: superseding)
        ])
        let next = try XCTUnwrap(WindowAdmissionTestSupport.frameRequest(
            ledger, pid: pid, window: window, frame: tall
        ))

        XCTAssertEqual(next.currentFrameHint, medium)
    }
}
