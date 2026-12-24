// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
import OmniWMAutomation

extension WMController {
    var capturesFocusedTabAnchor: Bool {
        initialPlacementPolicies.canUseFocusedTab || hasNewWindowRules
    }

    func newWindowPlacement(
        for token: WindowToken,
        metadata: borrowing ManagedReplacementMetadata,
        context: borrowing InitialPlacementContext
    ) -> InitialWindowPlacement? {
        let workspaceId = metadata.workspaceId
        guard hasNewWindowRules, allowsInitialPlacement(for: token),
              let niri = newWindowAnchor(for: token, in: workspaceId, context: context),
              !workspaceManager.hasPreparedAdmissionRestore(for: token, metadata: metadata)
        else { return nil }
        return InitialWindowPlacement(workspaceId: workspaceId, niri: niri)
    }

    func newWindowAnchor(
        for token: WindowToken,
        in workspaceId: WorkspaceDescriptor.ID,
        context: borrowing InitialPlacementContext
    ) -> NiriInitialPlacement? {
        guard hasNewWindowRules, workspaceManager.activeLayoutKind(for: workspaceId) == .niri,
              let anchor = context.tabAnchor(for: token, in: workspaceId)
        else { return nil }
        let policy = ConfigPlacementPolicy.NiriPolicy(
            otherwise: .default,
            atColumnCount: 0,
            atCountAction: .default
        )
        return NiriInitialPlacement(workspaceId: workspaceId, action: policy, anchor: anchor)
    }
}
