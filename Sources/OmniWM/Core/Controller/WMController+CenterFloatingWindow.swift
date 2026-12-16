// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
import OmniWMAutomation

enum FloatingPlacement: Equatable {
    case sizeAndCenter
    case center
    case centerBottom

    init?(_ command: IPCWindowStateCommand) {
        switch command {
        case .sizeAndCenterFloating: self = .sizeAndCenter
        case .centerFloating: self = .center
        case .centerFloatingAtBottom: self = .centerBottom
        case .toggleFloating,
             .close: return nil
        }
    }
}

struct PendingFloatingPlacement: Equatable {
    let placement: FloatingPlacement
    let requested: CGRect
    let area: CGRect
}

extension WMController {
    func placeFocusedFloatingWindow(_ command: IPCWindowStateCommand) -> ExternalCommandResult {
        guard let placement = FloatingPlacement(command),
              let token = focusedManagedTokenForCommand()
        else { return .notFound }
        guard let entry = workspaceManager.entry(for: token), entry.mode == .floating,
              let handle = workspaceManager.handle(for: token),
              let area = area(for: entry.workspaceId),
              let current = entry.floatingState?.lastFrame ?? entry.observedState.frame
        else { return .noChange }
        let size = placement == .sizeAndCenter
            ? Self.sharedFloatingSize(
                in: area.workingFrame.size,
                share: settings.centerFloatingWindow,
                constraints: layoutRefreshController.cachedLayoutConstraints(
                    for: token,
                    bounds: (workArea: area.workingFrame.size, cappedAxes: .none)
                )
            )
            : current.size
        let frame = Self.floatingFrame(placement, size: size, in: area.workingFrame)
        guard placeFloatingWindow(handle, frame: frame) else { return .noChange }
        let requested = workspaceManager.floatingState(for: token)?.lastFrame ?? frame
        pendingFloatingPlacements[token] = Self.sameFrame(requested, current)
            ? nil
            : PendingFloatingPlacement(placement: placement, requested: requested, area: area.workingFrame)
        return .executed
    }

    func settleFloatingPlacement(for token: WindowToken, target: CGRect, observed: CGRect?) {
        guard let pending = pendingFloatingPlacements[token],
              Self.sameFrame(target, pending.requested)
        else { return }
        pendingFloatingPlacements[token] = nil
        guard let observed, !Self.sameSize(observed.size, pending.requested.size),
              let handle = workspaceManager.handle(for: token)
        else { return }
        _ = placeFloatingWindow(
            handle,
            frame: Self.floatingFrame(pending.placement, size: observed.size, in: pending.area)
        )
    }

    static func sharedFloatingSize(
        in area: CGSize,
        share: SettingsExport.CenterFloatingWindow,
        constraints: WindowSizeConstraints
    ) -> CGSize {
        CGSize(
            width: constraints.clampWidth((area.width * share.widthPercent / 100).rounded()),
            height: constraints.clampHeight((area.height * share.heightPercent / 100).rounded())
        )
    }

    static func floatingFrame(_ placement: FloatingPlacement, size: CGSize, in area: CGRect) -> CGRect {
        let width = min(size.width, area.width)
        let height = min(size.height, area.height)
        let y = placement == .centerBottom ? area.minY : (area.midY - height / 2).rounded()
        return CGRect(x: (area.midX - width / 2).rounded(), y: y, width: width, height: height)
    }

    private static func sameSize(_ lhs: CGSize, _ rhs: CGSize) -> Bool {
        abs(lhs.width - rhs.width) <= 1 && abs(lhs.height - rhs.height) <= 1
    }

    private static func sameTopLeft(_ lhs: CGRect, _ rhs: CGRect) -> Bool {
        abs(lhs.minX - rhs.minX) <= 1 && abs(lhs.maxY - rhs.maxY) <= 1
    }

    private static func sameFrame(_ lhs: CGRect, _ rhs: CGRect) -> Bool {
        sameSize(lhs.size, rhs.size) && sameTopLeft(lhs, rhs)
    }
}
