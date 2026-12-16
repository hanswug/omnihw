// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

extension SurfaceReconciler {
    func noteSessionStateChanged(_ scope: SessionSurfaceInvalidationScope) {
        checkSelectedTabWhenFocused()
        switch scope {
        case .full:
            noteWorldChanged()
        case .border,
             .layoutEdge:
            noteBorderChanged()
        case .bars:
            noteInvalidation(.bars)
        }
    }

    func noteOverviewVisibilityChanged(isOpen _: Bool) {
        noteBorderChanged()
    }

    func applyBorderSettings(_: BorderSettings, bordersEnabled: Bool) {
        if !bordersEnabled {
            cleanupBorder()
        }
        noteBorderChanged()
    }
}
