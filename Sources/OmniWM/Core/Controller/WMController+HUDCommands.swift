// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

struct HUDCommandSnapshot {
    let workspaceId: WorkspaceDescriptor.ID?
    let page: NiriPagePosition?
    let wasFloating: Bool
}

extension WMController {
    func hudSnapshot() -> HUDCommandSnapshot? {
        guard settings.hud else { return nil }
        let workspaceId = activeWorkspace()?.id
        let token = focusedManagedTokenForCommand()
        let wasFloating = token.map { token in
            workspaceManager.manualLayoutOverride(for: token).map { $0 == .forceFloat }
                ?? (workspaceManager.windowMode(for: token) == .floating)
        } ?? false
        return HUDCommandSnapshot(
            workspaceId: workspaceId,
            page: workspaceId.flatMap(hudPagePosition(in:)),
            wasFloating: wasFloating
        )
    }

    func showHUD(after command: HotkeyCommand, result: ExternalCommandResult, before: HUDCommandSnapshot?) {
        guard let before, result == .executed else { return }
        if let message = hudMessage(for: command, before: before) {
            showHUD(message)
            return
        }
        guard let workspaceId = activeWorkspace()?.id else { return }
        if workspaceId != before.workspaceId, let message = workspaceHUDMessage(for: workspaceId) {
            showHUD(message, in: workspaceId)
        } else if let page = hudPagePosition(in: workspaceId), page.count > 1, page != before.page {
            showHUD(.page(number: page.number, count: page.count), in: workspaceId)
        }
    }

    private func hudMessage(for command: HotkeyCommand, before: HUDCommandSnapshot) -> HUDMessage? {
        switch command {
        case .fullscreen(.managed):
            focusedNiriWindow().map { .fullscreen($0.isFullscreen) }
        case .sizing(.toggleContainerFullPrimarySpan):
            focusedNiriColumnSpansFully().map(HUDMessage.fullContainer)
        case .sizing(.setVisibleContainers):
            activeWorkspace().map { .visibleContainers(visibleContainerCount(for: $0.id)) }
        case .workspace(.cyclePadding):
            activeWorkspace().map { workspace in
                .padding(paddingPreset(for: workspace.id)?.name)
            }
        case .workspace(.toggleLayout),
             .workspace(.setLayout):
            activeWorkspace().map { .layout(workspaceManager.activeLayoutKind(for: $0.id)) }
        case .windowState(.toggleFloating):
            .floating(!before.wasFloating)
        default:
            nil
        }
    }

    private func workspaceHUDMessage(for workspaceId: WorkspaceDescriptor.ID) -> HUDMessage? {
        guard let name = workspaceManager.descriptor(for: workspaceId)?.name,
              let monitorId = workspaceManager.monitorId(for: workspaceId)
        else { return nil }
        let onDisplay = workspaceManager.workspaces(on: monitorId).map(\.id)
        guard let index = onDisplay.firstIndex(of: workspaceId) else { return nil }
        return .workspace(
            name: settings.workspaces.displayName(for: name),
            number: index + 1,
            count: onDisplay.count
        )
    }

    private func focusedNiriWindow() -> NiriWindow? {
        guard let token = focusedManagedTokenForCommand(),
              let workspaceId = workspaceManager.workspace(for: token)
        else { return nil }
        return niriEngine?.findNode(for: token, in: workspaceId)
    }

    private func focusedNiriColumnSpansFully() -> Bool? {
        guard let window = focusedNiriWindow(),
              let column = window.parent as? NiriContainer,
              let workspaceId = workspaceManager.workspace(for: window.token),
              let monitor = workspaceManager.monitor(for: workspaceId)
        else { return nil }
        return settings.monitors.effectiveOrientation(for: monitor) == .horizontal
            ? column.isFullWidth : column.isFullHeight
    }

    private func visibleContainerCount(for workspaceId: WorkspaceDescriptor.ID) -> Int {
        niriEngine?.pageVisibleCount(in: workspaceId) ?? settings.niri.visibleContainerCount
    }

    func hudSizingGeometry(in workspaceId: WorkspaceDescriptor.ID) -> NiriSizingGeometry? {
        guard workspaceManager.activeLayoutKind(for: workspaceId) == .niri,
              let monitor = workspaceManager.monitor(for: workspaceId)
        else { return nil }
        let area = area(for: workspaceId, on: monitor)
        return NiriSizingGeometry(
            workingFrame: area.niriWorkingFrame,
            gaps: area.innerGap,
            orientation: settings.monitors.effectiveOrientation(for: monitor)
        )
    }

    func hudPagePosition(in workspaceId: WorkspaceDescriptor.ID) -> NiriPagePosition? {
        guard let engine = niriEngine, let geometry = hudSizingGeometry(in: workspaceId) else { return nil }
        return engine.pagePosition(
            state: workspaceManager.niriViewportState(for: workspaceId),
            geometry: geometry,
            in: workspaceId
        )
    }
}
