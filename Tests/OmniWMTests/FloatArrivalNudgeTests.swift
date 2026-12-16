// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import CoreGraphics
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class FloatArrivalNudgeTests: XCTestCase {
    private let area = CGRect(x: 8, y: 66, width: 3824, height: 1254)

    func testAFrameInsideTheAreaIsLeftAlone() {
        let frame = CGRect(x: area.minX + 100, y: area.minY + 100, width: 400, height: 300)
        XCTAssertEqual(WMController.nudged(frame, into: area), frame)
    }

    func testAFrameOverTheTopSlidesDownAndKeepsItsColumn() {
        let frame = CGRect(x: 1605, y: area.maxY - 200, width: 629, height: 646)
        let nudged = WMController.nudged(frame, into: area)
        XCTAssertEqual(nudged.size, frame.size)
        XCTAssertEqual(nudged.minX, frame.minX)
        XCTAssertEqual(nudged.maxY, area.maxY)
    }

    func testAFrameOverACornerMovesInOnBothAxes() {
        let frame = CGRect(x: area.minX - 50, y: area.maxY - 100, width: 400, height: 300)
        let nudged = WMController.nudged(frame, into: area)
        XCTAssertEqual(nudged.size, frame.size)
        XCTAssertEqual(nudged.minX, area.minX)
        XCTAssertEqual(nudged.maxY, area.maxY)
    }

    func testAFrameLargerThanTheAreaIsShrunkToIt() {
        let frame = CGRect(x: 0, y: 0, width: area.width * 2, height: area.height * 2)
        XCTAssertEqual(WMController.nudged(frame, into: area), area)
    }

    func testANewFloatArrivingOverTheAreaEdgeIsStoredAndPlacedInside() throws {
        let controller = WindowAdmissionTestSupport.controller()
        let token = WindowToken(pid: 468_115, windowId: 468_116)
        let windowId = UInt32(token.windowId)
        let windowInfo = WindowServerInfo(
            id: windowId,
            pid: token.pid,
            level: 0,
            frame: CGRect(x: 40, y: 0, width: 420, height: 260)
        )
        controller.windowDispositionEvaluationForTests = { _ in
            Self.readOnlyEvaluation(token: token, windowInfo: windowInfo)
        }

        guard case let .prepared(candidate) = controller.axEventHandler.prepareCreateCandidate(
            windowId: windowId,
            windowInfo: windowInfo,
            fallbackToken: token,
            fallbackAXRef: WindowAdmissionTestSupport.axRef(for: token)
        ) else {
            return XCTFail("Expected a prepared create")
        }
        controller.axEventHandler.trackPreparedCreate(candidate)

        let entry = try XCTUnwrap(controller.workspaceManager.entry(for: token))
        XCTAssertEqual(entry.mode, .floating)
        let workingFrame = try XCTUnwrap(controller.area(for: entry.workspaceId)?.workingFrame)
        let arrived = ScreenCoordinateSpace.toAppKit(rect: windowInfo.frame)
        XCTAssertFalse(workingFrame.contains(arrived))
        let stored = try XCTUnwrap(controller.workspaceManager.floatingState(for: token)?.lastFrame)
        XCTAssertEqual(stored, WMController.nudged(arrived, into: workingFrame))
        XCTAssertTrue(workingFrame.contains(stored))
    }

    func testOmniHWsSettingsWindowArrivingOverTheTopIsNudgedInside() throws {
        let fixture = try HostedSettingsWindowFixture()
        defer { fixture.close() }
        let window = fixture.makeWindow()
        let workspace = try XCTUnwrap(fixture.controller.activeWorkspace()?.id)
        let workingFrame = try XCTUnwrap(fixture.controller.area(for: workspace)?.workingFrame)
        let arriving = CGRect(
            x: workingFrame.minX + 40, y: workingFrame.maxY - 200,
            width: window.frame.width, height: window.frame.height
        )
        window.setFrame(arriving, display: false)
        XCTAssertFalse(workingFrame.contains(window.frame))

        let token = try XCTUnwrap(fixture.admit(window))

        let expected = WMController.nudged(arriving, into: workingFrame)
        XCTAssertEqual(fixture.controller.workspaceManager.floatingState(for: token)?.lastFrame, expected)
        XCTAssertEqual(window.frame, expected)
    }

    private static func readOnlyEvaluation(
        token: WindowToken,
        windowInfo: WindowServerInfo
    ) -> WMController.WindowDecisionEvaluation {
        let facts = WindowRuleFacts(
            appName: "Proxy",
            ax: AXWindowFacts(
                role: kAXWindowRole as String,
                subrole: kAXStandardWindowSubrole as String,
                title: "Proxy",
                hasCloseButton: true,
                hasFullscreenButton: true,
                fullscreenButtonEnabled: true,
                hasZoomButton: true,
                hasMinimizeButton: true,
                appPolicy: .regular,
                bundleId: "example.proxy",
                attributeFetchSucceeded: true
            ),
            sizeConstraints: nil,
            windowServer: windowInfo
        )
        return WMController.WindowDecisionEvaluation(
            token: token,
            facts: facts,
            decision: WindowDecision(
                disposition: .managed,
                source: .userRule(UUID()),
                layoutDecisionKind: .explicitLayout,
                workspaceName: nil,
                ruleEffects: .none,
                admissionHints: .none,
                ruleProvenance: .none,
                heuristicReasons: [],
                deferredReason: nil
            ),
            appFullscreen: false,
            manualOverride: nil,
            admissionGeometry: WindowAdmissionGeometryEvidence(isSizeSettable: false, frame: windowInfo.frame)
        )
    }
}
