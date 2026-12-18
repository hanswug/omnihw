// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

enum ScratchpadPlacement {
    typealias Move = SettingsExport.ScratchpadAutoMove

    enum AxisAlignment {
        case start, middle, end
    }

    static let cascadeStep: CGFloat = 28

    static func share(of size: CGSize, in area: CGRect) -> CGSize {
        guard area.width > 0, area.height > 0 else { return CGSize(width: 1, height: 1) }
        return CGSize(width: min(1, size.width / area.width), height: min(1, size.height / area.height))
    }

    static func fittedSize(_ share: CGSize, in area: CGRect) -> CGSize {
        CGSize(width: (share.width * area.width).rounded(), height: (share.height * area.height).rounded())
    }

    static func frames(
        sizes: [CGSize],
        current: [CGRect],
        in area: CGRect,
        horizontal: Move.Horizontal,
        vertical: Move.Vertical,
        step: CGFloat = cascadeStep
    ) -> [CGRect] {
        let steps = CGFloat(max(0, sizes.count - 1))
        let width = Axis(start: area.minX, length: area.width, inset: horizontal == .keep ? 0 : steps * step)
        let height = Axis(start: area.minY, length: area.height, inset: vertical == .keep ? 0 : steps * step)
        let capped = sizes.map {
            CGSize(width: width.capped($0.width), height: height.capped($0.height))
        }
        let xs = width.starts(
            lengths: capped.map(\.width),
            current: current.map(\.minX),
            alignment: horizontal.placementAlignment,
            step: step,
            mirrored: horizontal == .right
        )
        let tops = height.starts(
            lengths: capped.map(\.height),
            current: current.map { area.maxY - $0.maxY + area.minY },
            alignment: vertical.placementAlignment,
            step: step,
            mirrored: false
        )
        return capped.indices.map { index in
            let size = capped[index]
            let y = area.maxY - (tops[index] - area.minY) - size.height
            return CGRect(x: xs[index], y: y, width: size.width, height: size.height)
        }
    }

    private struct Axis {
        let start: CGFloat
        let length: CGFloat
        let inset: CGFloat

        func capped(_ value: CGFloat) -> CGFloat {
            max(1, min(value, length - inset))
        }

        func starts(
            lengths: [CGFloat],
            current: [CGFloat],
            alignment: AxisAlignment?,
            step: CGFloat,
            mirrored: Bool
        ) -> [CGFloat] {
            guard let alignment else {
                return zip(lengths, current).map { length, origin in
                    min(max(origin, start), start + self.length - length)
                }
            }
            let span = lengths.indices.map { CGFloat($0) * step + lengths[$0] }.max() ?? 0
            let groupStart = switch alignment {
            case .start: start
            case .middle: (start + (length - span) / 2).rounded()
            case .end: start + length - span
            }
            return lengths.indices.map { index in
                let offset = CGFloat(index) * step
                return mirrored ? groupStart + span - offset - lengths[index] : groupStart + offset
            }
        }
    }
}

extension ScratchpadMoveHorizontal {
    var placementAlignment: ScratchpadPlacement.AxisAlignment? {
        switch self {
        case .left: .start
        case .middle: .middle
        case .right: .end
        case .keep: nil
        }
    }
}

extension ScratchpadMoveVertical {
    var placementAlignment: ScratchpadPlacement.AxisAlignment? {
        switch self {
        case .top: .start
        case .middle: .middle
        case .bottom: .end
        case .keep: nil
        }
    }
}
