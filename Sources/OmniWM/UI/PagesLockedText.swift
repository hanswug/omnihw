// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

extension View {
    func lockedByPages() -> some View {
        disabled(true).foregroundStyle(.secondary)
    }
}

enum PagesLockedText {
    static let visibleContainers = "Each page holds up to this many whole columns and fills the display."
    static let scrolling = "Not used: OmniHW shows whole pages."
    static let fill = "Always on: every page fills the display."
    static let singleWindow = "Always Full Screen: a lone window is a page of its own."
    static let keptSizes = "Not used: pages refill after this change."
}
