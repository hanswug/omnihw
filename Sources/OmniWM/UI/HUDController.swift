// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Observation
import OmniWMAutomation
import SwiftUI

@MainActor
final class HUDController {
    struct Source: Equatable {
        let workspaceId: UUID
        let monitorId: Monitor.ID
    }

    static let surfaceId = "hud"
    static let size = CGSize(width: 200, height: 200)
    private static let cornerRadius: CGFloat = 18
    private static let fadeIn: TimeInterval = 0.12
    private static let fadeOut: TimeInterval = 0.25
    static let hold = Duration.milliseconds(900)

    private let ownedWindowRegistry: OwnedWindowRegistry
    private let sleep: @MainActor (Duration) async throws -> Void
    private let model = HUDModel()
    private var panel: NSPanel?
    private(set) var dismissalTask: Task<Void, Never>?
    private(set) var generation = 0
    private(set) var source: Source?
    private(set) var message: HUDMessage?
    var pendingNewWindows: Set<WindowToken> = []

    init(
        ownedWindowRegistry: OwnedWindowRegistry = .shared,
        sleep: @escaping @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.ownedWindowRegistry = ownedWindowRegistry
        self.sleep = sleep
    }

    isolated deinit {
        destroy()
    }

    func show(_ message: HUDMessage, on displayFrame: CGRect, motion: MotionSnapshot, source: Source) {
        dismissalTask?.cancel()
        generation += 1
        self.source = source
        self.message = message
        model.message = message
        let panel = preparePanel()
        panel.setFrame(Self.panelFrame(on: displayFrame), display: true)
        if panel.isVisible || !motion.animationsEnabled {
            panel.alphaValue = 1
        } else {
            panel.alphaValue = 0
            NSAnimationContext.runAnimationGroup { context in
                context.duration = Self.fadeIn
                panel.animator().alphaValue = 1
            }
        }
        panel.orderFrontRegardless()

        let shownGeneration = generation
        let sleep = sleep
        dismissalTask = Task { @MainActor [weak self] in
            do {
                try await sleep(Self.hold)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            self?.fadeOut(generation: shownGeneration, animated: motion.animationsEnabled)
        }
    }

    func hide() {
        dismissalTask?.cancel()
        dismissalTask = nil
        source = nil
        message = nil
        panel?.orderOut(nil)
    }

    func destroy() {
        hide()
        guard let panel else { return }
        ownedWindowRegistry.unregister(surfaceId: Self.surfaceId)
        panel.close()
        self.panel = nil
    }

    func finishFade(generation shownGeneration: Int) {
        guard generation == shownGeneration else { return }
        hide()
    }

    static func panelFrame(on displayFrame: CGRect) -> CGRect {
        CGRect(
            x: (displayFrame.midX - size.width / 2).rounded(),
            y: (displayFrame.midY - size.height / 2).rounded(),
            width: size.width,
            height: size.height
        )
    }

    private func fadeOut(generation shownGeneration: Int, animated: Bool) {
        guard let panel, animated else {
            hide()
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fadeOut
            panel.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                self?.finishFade(generation: shownGeneration)
            }
        }
    }

    private func preparePanel() -> NSPanel {
        if let panel { return panel }
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Self.size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        let effect = NSVisualEffectView(frame: NSRect(origin: .zero, size: Self.size))
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.maskImage = Self.roundedMask(radius: Self.cornerRadius)
        let content = NSHostingView(rootView: HUDView(model: model, size: Self.size))
        content.frame = effect.bounds
        content.autoresizingMask = [.width, .height]
        effect.addSubview(content)
        panel.contentView = effect

        ownedWindowRegistry.register(
            panel,
            surfaceId: Self.surfaceId,
            policy: SurfacePolicy(
                kind: .hud,
                hitTestPolicy: .passthrough,
                capturePolicy: .excluded,
                suppressesManagedFocusRecovery: false
            )
        )
        self.panel = panel
        return panel
    }

    private static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}

@MainActor @Observable
private final class HUDModel {
    var message: HUDMessage?
}

private struct HUDView: View {
    let model: HUDModel
    let size: CGSize

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: model.message?.symbol ?? "checkmark.circle")
                .font(.system(size: 64, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .frame(height: 76)
            Text(verbatim: model.message?.text ?? "")
                .font(.system(size: 17, weight: .semibold))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 14)
        }
        .foregroundStyle(.primary)
        .frame(width: size.width, height: size.height)
        .accessibilityElement(children: .combine)
    }
}
