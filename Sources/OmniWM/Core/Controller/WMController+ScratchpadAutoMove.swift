// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

final class ScratchpadFitMemory {
    var shares: [WindowToken: CGSize] = [:]
}

extension WMController {
    func moveRevealingScratchpad(
        _ entries: [WindowState],
        in index: ScratchpadIndex,
        on workspaceId: WorkspaceDescriptor.ID,
        monitor: Monitor
    ) {
        let move = settings.scratchpadAutoMove(for: index.rawValue)
        guard settings.scratchpadAutoMove, move.acts else { return }
        let area = scratchpadMoveArea(for: workspaceId, on: monitor, outerGaps: move.outerGaps)
        let members = entries.compactMap { entry -> (token: WindowToken, frame: CGRect)? in
            guard entry.mode == .floating,
                  let frame = workspaceManager.resolvedFloatingFrame(for: entry.token, preferredMonitor: monitor)
            else { return nil }
            return (entry.token, frame)
        }
        let sizes = members.map { member in
            guard move.autoFit else { return member.frame.size }
            let share = scratchpadFit.shares[member.token] ?? ScratchpadPlacement.share(of: member.frame.size, in: area)
            return ScratchpadPlacement.fittedSize(share, in: area)
        }
        let placed = ScratchpadPlacement.frames(
            sizes: sizes,
            current: members.map(\.frame),
            in: area,
            horizontal: move.horizontal,
            vertical: move.vertical
        )
        for (member, frame) in zip(members, placed) where frame != member.frame {
            workspaceManager.updateFloatingGeometry(frame: frame, for: member.token, referenceMonitor: monitor)
        }
    }

    func noteScratchpadFitShare(for entry: WindowState, monitor: Monitor) {
        guard settings.scratchpadAutoMove,
              let index = workspaceManager.scratchpadIndex(for: entry.token),
              case let move = settings.scratchpadAutoMove(for: index.rawValue), move.autoFit,
              let frame = workspaceManager.resolvedFloatingFrame(for: entry.token, preferredMonitor: monitor)
        else { return }
        let area = scratchpadMoveArea(for: entry.workspaceId, on: monitor, outerGaps: move.outerGaps)
        guard area.insetBy(dx: -2, dy: -2).contains(frame) else { return }
        scratchpadFit.shares[entry.token] = ScratchpadPlacement.share(of: frame.size, in: area)
    }

    func placeShownScratchpadsAfterDisplayChange() {
        guard settings.scratchpadAutoMove else { return }
        for slot in ScratchpadIndex.range {
            guard let index = ScratchpadIndex(slot) else { continue }
            let shown = scratchpadEntries(in: index).filter { workspaceManager.hiddenState(for: $0.token) == nil }
            guard let first = shown.first,
                  let monitor = workspaceManager.monitor(for: first.workspaceId) else { continue }
            moveRevealingScratchpad(shown, in: index, on: first.workspaceId, monitor: monitor)
        }
    }

    func scratchpadMoveArea(for workspaceId: WorkspaceDescriptor.ID, on monitor: Monitor, outerGaps: Bool) -> CGRect {
        guard !outerGaps else { return area(for: workspaceId, on: monitor).workingFrame }
        let gaps = settings.gaps.resolved(for: monitor)
        let noGaps = ResolvedGapSettings(
            innerGap: gaps.innerGap,
            outerGapLeft: 0,
            outerGapRight: 0,
            outerGapTop: 0,
            outerGapBottom: 0,
            fullscreenUsesOuterGaps: true
        )
        return layoutFrames(for: monitor, scale: backingScaleFactor(for: monitor), source: .outerGaps(noGaps))
            .workingFrame
    }
}
