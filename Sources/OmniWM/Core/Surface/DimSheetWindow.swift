// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit

final class DimSheetWindow: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        level = .normal
        collectionBehavior = [.transient, .ignoresCycle, .fullScreenNone]
        isReleasedWhenClosed = false
        animationBehavior = .none
        backgroundColor = .black
        alphaValue = 0
    }

    override var canBecomeKey: Bool {
        false
    }

    override var canBecomeMain: Bool {
        false
    }

    func show(frame: CGRect, color: NSColor, alpha: CGFloat, below target: UInt32?) {
        if self.frame != frame { setFrame(frame, display: false) }
        if backgroundColor != color { backgroundColor = color }
        alphaValue = alpha
        if !isVisible { orderFrontRegardless() }
        SkyLight.shared.orderWindow(
            UInt32(windowNumber),
            relativeTo: target ?? 0,
            order: target == nil ? .above : .below
        )
        if let target { order(.below, directlyRelativeTo: target) }
    }

    func hide() {
        guard isVisible else { return }
        orderOut(nil)
    }
}
