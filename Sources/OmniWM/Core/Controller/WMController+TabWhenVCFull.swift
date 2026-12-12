// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

extension WMController {
    func toggleTabWhenVCFull() -> ExternalCommandResult {
        settings.niri.tabWhenVCFull.toggle()
        refreshStatusBar()
        showTabWhenVCFullToast(settings.niri.tabWhenVCFull)
        return .executed
    }

    var capturesFocusedTabAnchor: Bool {
        initialPlacementPolicies.canUseFocusedTab || settings.niri.tabWhenVCFullUntracked
    }

    func tabWhenVCFullPlacement(
        for token: WindowToken,
        metadata: borrowing ManagedReplacementMetadata,
        context: borrowing InitialPlacementContext
    ) -> InitialWindowPlacement? {
        let workspaceId = metadata.workspaceId
        guard settings.niri.tabWhenVCFullUntracked, allowsInitialPlacement(for: token),
              let niri = tabWhenVCFullNiriPlacement(for: token, in: workspaceId, context: context),
              !workspaceManager.hasPreparedAdmissionRestore(for: token, metadata: metadata)
        else { return nil }
        return InitialWindowPlacement(workspaceId: workspaceId, niri: niri)
    }

    func tabWhenVCFullNiriPlacement(
        for token: WindowToken,
        in workspaceId: WorkspaceDescriptor.ID,
        context: borrowing InitialPlacementContext
    ) -> NiriInitialPlacement? {
        guard settings.niri.tabWhenVCFullUntracked,
              workspaceManager.activeLayoutKind(for: workspaceId) == .niri,
              let monitor = workspaceManager.monitor(for: workspaceId),
              let name = workspaceManager.descriptor(for: workspaceId)?.name
        else { return nil }
        let count = visibleContainerCount(forWorkspaceNamed: name, on: monitor)
        let policy = ConfigPlacementPolicy.NiriPolicy(
            otherwise: .default,
            atColumnCount: Int32(count),
            atCountAction: .focusedTab
        )
        let anchor = context.tabAnchor(for: token, in: workspaceId)
        return NiriInitialPlacement(workspaceId: workspaceId, action: policy, anchor: anchor)
    }

    private func showTabWhenVCFullToast(_ isOn: Bool) {
        guard let workspace = activeWorkspace(),
              let monitor = workspaceManager.monitor(for: workspace.id)
        else { return }
        let focusFrame = workspaceManager.borderFocusToken.flatMap(preferredKeyboardFocusFrame(for:))
        columnModeToast.show(
            .tabWhenVCFull(isOn),
            columnFrame: focusFrame ?? monitor.visibleFrame,
            visibleFrame: monitor.visibleFrame,
            motion: motionPolicy.snapshot(),
            source: .init(workspaceId: workspace.id, monitorId: monitor.id)
        )
    }
}
