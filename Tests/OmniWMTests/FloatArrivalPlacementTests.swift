// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import CoreGraphics
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class FloatArrivalPlacementTests: XCTestCase {
    private let area = CGRect(x: 8, y: 66, width: 3824, height: 1254)

    func testAFrameInsideTheAreaIsLeftAloneWhenTheToggleIsOff() {
        let frame = CGRect(x: area.minX + 100, y: area.minY + 100, width: 400, height: 300)
        XCTAssertEqual(WMController.arrivalFrame(frame, in: area, centersEvery: false), frame)
    }

    func testAFrameInsideTheAreaIsCenteredWhenTheToggleIsOn() {
        let frame = CGRect(x: area.minX + 100, y: area.minY + 100, width: 400, height: 300)
        XCTAssertEqual(WMController.arrivalFrame(frame, in: area, centersEvery: true), centered(frame.size, in: area))
    }

    func testAFrameOverTheTopIsCenteredAtItsOwnSize() {
        let frame = CGRect(x: 1605, y: area.maxY - 200, width: 629, height: 646)
        for centersEvery in [false, true] {
            XCTAssertEqual(
                WMController.arrivalFrame(frame, in: area, centersEvery: centersEvery), centered(frame.size, in: area)
            )
        }
    }

    func testAFrameOverACornerIsCentered() {
        let frame = CGRect(x: area.minX - 50, y: area.maxY - 100, width: 400, height: 300)
        XCTAssertEqual(WMController.arrivalFrame(frame, in: area, centersEvery: false), centered(frame.size, in: area))
    }

    func testAFrameLargerThanTheAreaIsShrunkToIt() {
        let frame = CGRect(x: 0, y: 0, width: area.width * 2, height: area.height * 2)
        for centersEvery in [false, true] {
            XCTAssertEqual(WMController.arrivalFrame(frame, in: area, centersEvery: centersEvery), area)
        }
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
        XCTAssertEqual(stored, centered(arrived.size, in: workingFrame))
        XCTAssertTrue(workingFrame.contains(stored))
    }

    func testOmniHWsSettingsWindowArrivingOverTheTopIsCentered() throws {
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

        let expected = centered(arriving.size, in: workingFrame)
        XCTAssertEqual(fixture.controller.workspaceManager.floatingState(for: token)?.lastFrame, expected)
        XCTAssertEqual(window.frame, expected)
    }

    func testOmniHWsSettingsWindowInsideTheAreaStaysUnlessTheToggleIsOn() throws {
        for centersEvery in [false, true] {
            let fixture = try HostedSettingsWindowFixture()
            defer { fixture.close() }
            fixture.controller.settings.centerFloatingWindow.newWindows = centersEvery
            let window = fixture.makeWindow()
            let workspace = try XCTUnwrap(fixture.controller.activeWorkspace()?.id)
            let workingFrame = try XCTUnwrap(fixture.controller.area(for: workspace)?.workingFrame)
            let arriving = CGRect(
                x: workingFrame.minX + 40, y: workingFrame.minY + 40,
                width: window.frame.width, height: window.frame.height
            )
            window.setFrame(arriving, display: false)
            XCTAssertTrue(workingFrame.contains(window.frame))

            let token = try XCTUnwrap(fixture.admit(window))

            let expected = centersEvery ? centered(arriving.size, in: workingFrame) : arriving
            XCTAssertEqual(fixture.controller.workspaceManager.floatingState(for: token)?.lastFrame, expected)
            XCTAssertEqual(window.frame, expected)
        }
    }

    private func centered(_ size: CGSize, in area: CGRect) -> CGRect {
        let width = min(size.width, area.width)
        let height = min(size.height, area.height)
        return CGRect(
            x: (area.midX - width / 2).rounded(), y: (area.midY - height / 2).rounded(), width: width, height: height
        )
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
