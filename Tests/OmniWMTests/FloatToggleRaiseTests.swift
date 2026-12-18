// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import ApplicationServices
import Foundation
@testable import OmniWM
import XCTest

@MainActor
final class FloatToggleRaiseTests: XCTestCase {
    private enum FocusOperation: Equatable {
        case focus(WindowToken)
        case raise
        case workerRaise(WindowToken)
    }

    private final class FocusRecorder {
        var operations: [FocusOperation] = []
    }

    func testTogglingFloatFrontsAndRaisesTheWindowAfterLayoutBothWays() throws {
        let recorder = FocusRecorder()
        let controller = makeController(recorder: recorder)
        let workspaceId = try XCTUnwrap(controller.workspaceManager.workspaceId(for: "1", createIfMissing: true))
        _ = controller.workspaceManager.focusWorkspace(named: "1")
        controller.niriLayoutHandler.enableNiriLayout()
        controller.layoutRefreshController.resetState()
        let engine = try XCTUnwrap(controller.niriEngine)
        let left = addWindow(pid: 830_501, windowId: 830_601, to: workspaceId, controller: controller)
        let right = addWindow(pid: 830_502, windowId: 830_602, to: workspaceId, controller: controller)
        let leftNode = engine.addWindow(token: left, to: workspaceId, afterSelection: nil)
        let rightNode = engine.addWindow(token: right, to: workspaceId, afterSelection: leftNode.id)
        _ = controller.workspaceManager.commitWorkspaceSelection(
            nodeId: rightNode.id,
            focusedToken: right,
            in: workspaceId,
            onMonitor: controller.workspaceManager.monitorId(for: workspaceId)
        )
        _ = controller.workspaceManager.setManagedFocus(right, in: workspaceId)

        for _ in 0 ..< 2 {
            recorder.operations.removeAll()
            let blocker = try LayoutRefreshTestSupport.block(controller, in: workspaceId, reason: .layoutCommand)
            defer { LayoutRefreshTestSupport.unblock(controller, blocker: blocker) }

            XCTAssertEqual(controller.commandHandler.performCommand(.windowState(.toggleFloating)), .executed)
            XCTAssertTrue(recorder.operations.isEmpty)
            let postLayout = try XCTUnwrap(
                controller.layoutRefreshController.layoutState.pendingRefresh?.postLayoutActions.first
            )
            XCTAssertTrue(postLayout.isCurrent(using: controller.workspaceManager))
            postLayout.runIfCurrent(using: controller.workspaceManager)
            XCTAssertEqual(recorder.operations, [.focus(right), .workerRaise(right)])
        }
    }

    private func makeController(recorder: FocusRecorder) -> WMController {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniWMFloatToggleRaiseTests-\(UUID().uuidString)", isDirectory: true)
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
        settings.niri.visibleContainerCount = 2
        let controller = WMController(
            settings: settings,
            windowFocusOperations: WindowFocusOperations(
                activateApp: { _ in },
                focusSpecificWindow: { pid, windowId, _ in
                    recorder.operations.append(.focus(WindowToken(pid: pid, windowId: Int(windowId))))
                },
                raiseWindow: { _ in recorder.operations.append(.raise) },
                enqueueRetryRaise: { pid, window, _, _, _ in
                    recorder.operations.append(.workerRaise(WindowToken(pid: pid, windowId: window.windowId)))
                    return true
                }
            )
        )
        let frame = CGRect(x: 0, y: 0, width: 1600, height: 900)
        let monitor = Monitor(
            id: .init(displayId: 830_701), displayId: 830_701, frame: frame, visibleFrame: frame,
            hasNotch: false, name: "Float Toggle"
        )
        controller.workspaceManager.applyMonitorConfigurationChange([monitor])
        return controller
    }

    private func addWindow(
        pid: pid_t,
        windowId: Int,
        to workspaceId: WorkspaceDescriptor.ID,
        controller: WMController
    ) -> WindowToken {
        controller.workspaceManager.addWindow(
            AXWindowRef(element: AXUIElementCreateApplication(pid), windowId: windowId),
            pid: pid,
            windowId: windowId,
            to: workspaceId
        )
    }
}
