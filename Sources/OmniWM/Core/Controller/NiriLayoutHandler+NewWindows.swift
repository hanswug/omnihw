// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension NiriLayoutHandler {
    struct ArrivalStack {
        let workspaceId: WorkspaceDescriptor.ID
        let stack: NiriArrivalStack
        let userActionCount: UInt64
    }

    func noteArrivals(pass: NiriLayoutPass) {
        guard let controller else { return }
        let notes = pass.engine.takeArrivalNotes()
        if let stack = notes.stacks.last {
            newestArrivalStack = ArrivalStack(
                workspaceId: pass.wsId, stack: stack, userActionCount: controller.userActionCount
            )
        }
        guard !notes.withoutRoom.isEmpty else { return }
        controller.hud.pendingNewWindows.subtract(notes.withoutRoom)
        controller.showHUD(.arrivalWithoutRoom, in: pass.wsId)
    }

    func unstackArrival(
        refusedBy token: WindowToken,
        in workspaceId: WorkspaceDescriptor.ID,
        engine: NiriLayoutEngine
    ) -> Bool {
        guard let controller, let newest = newestArrivalStack,
              newest.workspaceId == workspaceId, newest.userActionCount == controller.userActionCount,
              let refusing = engine.findNode(for: token, in: workspaceId),
              let column = refusing.parent as? NiriContainer,
              column.id == newest.stack.columnId, !column.isTabbed,
              column.windowNodes.contains(where: { $0.token == newest.stack.token }),
              refusesItsHeight(refusing, in: workspaceId),
              let handle = controller.workspaceManager.handle(for: newest.stack.token)
        else { return false }
        newestArrivalStack = nil
        let outcome = performStructuralMutation(handle: handle) { context, state in
            let interaction = NiriInteractionContext(
                workspaceId: context.wsId, motion: context.motion, workingFrame: context.workingFrame,
                gaps: context.gaps, orientation: context.orientation
            )
            guard context.engine.expelWindow(context.windowNode, to: .right, context: interaction, state: &state)
            else { return nil }
            context.engine.setColumnDisplay(
                newest.stack.previousDisplay, for: column, in: context.wsId, motion: context.motion,
                orientation: context.orientation, gaps: context.gaps
            )
            return NiriStructuralMutation(operation: .windowConsumedOrExpelled(token: context.windowNode.token))
        }
        guard commitNormalStructuralMutation(outcome) else { return false }
        controller.showHUD(.arrivalWithoutRoom, in: workspaceId)
        return true
    }

    private func refusesItsHeight(_ window: NiriWindow, in workspaceId: WorkspaceDescriptor.ID) -> Bool {
        guard let controller, let stacking = stackingExtent(in: workspaceId), let asked = window.frame,
              let axRef = controller.workspaceManager.entry(for: window.token)?.axRef,
              let shown = controller.mouseEventHandler.nativeWindowFrameProvider(axRef)
        else { return false }
        return stacking(shown) > stacking(asked) + AXRecentFrameWriteFailure.maxAcceptedSizeSnap
    }
}
