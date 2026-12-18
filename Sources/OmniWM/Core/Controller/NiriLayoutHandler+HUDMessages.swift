// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

struct PendingColumnMessage {
    enum Trigger {
        case layout(Monitor.ID)
        case overflowUndo(TimeInterval)
    }

    let message: HUDMessage
    let workspaceId: WorkspaceDescriptor.ID
    let userActionCount: UInt64
    let trigger: Trigger
}

extension NiriLayoutHandler {
    func queueColumnModeMessage(
        for column: NiriContainer,
        in workspaceId: WorkspaceDescriptor.ID,
        controller: WMController
    ) {
        guard let monitorId = controller.workspaceManager.monitorId(for: workspaceId) else {
            pendingColumnMessage = nil
            return
        }
        pendingColumnMessage = PendingColumnMessage(
            message: .columnMode(isTabbed: column.isTabbed, columnId: column.id),
            workspaceId: workspaceId,
            userActionCount: controller.userActionCount,
            trigger: .layout(monitorId)
        )
    }

    func presentPendingHUDMessage(in workspaceId: WorkspaceDescriptor.ID) {
        guard let controller, let pending = pendingColumnMessage, pending.workspaceId == workspaceId else { return }
        presentColumnMessage(pending, controller: controller)
    }

    private func presentColumnMessage(_ pending: PendingColumnMessage, controller: WMController) {
        guard let engine = controller.niriEngine else { return }
        let workspaceId = pending.workspaceId
        guard pending.userActionCount == controller.userActionCount else {
            pendingColumnMessage = nil
            return
        }
        switch pending.trigger {
        case let .layout(monitorId):
            guard controller.workspaceManager.visibleWorkspaceId(on: monitorId) == workspaceId else {
                pendingColumnMessage = nil
                return
            }
        case let .overflowUndo(undoneAt):
            if let step = engine.newestLayoutStep(in: workspaceId), step.timing.recordedAt > undoneAt {
                pendingColumnMessage = nil
                return
            }
            guard !hasPendingNiriAnimationWork(
                state: controller.workspaceManager.niriViewportState(for: workspaceId),
                driver: controller.workspaceManager.animationDriver,
                engine: engine,
                workspaceId: workspaceId
            ) else { return }
        }
        guard hasRenderedColumn(for: pending.message, in: workspaceId, engine: engine) else {
            if case .layout = pending.trigger { pendingColumnMessage = nil }
            return
        }
        pendingColumnMessage = nil
        controller.showHUD(pending.message, in: workspaceId)
    }

    private func hasRenderedColumn(
        for message: HUDMessage,
        in workspaceId: WorkspaceDescriptor.ID,
        engine: NiriLayoutEngine
    ) -> Bool {
        guard let followed = message.followed else { return true }
        let column = followed.window.flatMap { engine.findNode(for: $0, in: workspaceId)?.parent as? NiriContainer }
            ?? engine.liveColumn(withId: followed.columnId, in: workspaceId)
        guard let frame = column?.renderedFrame else { return false }
        return !frame.isNull && !frame.isInfinite && frame.width > 0 && frame.height > 0
    }
}
