// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension CGRect {
    func edgesRoundedToPhysicalPixels(scale: CGFloat) -> CGRect {
        let left = minX.roundedToPhysicalPixel(scale: scale)
        let bottom = minY.roundedToPhysicalPixel(scale: scale)
        return CGRect(
            x: left,
            y: bottom,
            width: maxX.roundedToPhysicalPixel(scale: scale) - left,
            height: maxY.roundedToPhysicalPixel(scale: scale) - bottom
        )
    }
}

extension DwindleLayoutDiffContext {
    func pixelFrame(_ frame: CGRect) -> CGRect {
        let scale = max(scale, 1.0)
        guard animationTime == nil else { return frame.roundedToPhysicalPixels(scale: scale) }
        return frame.edgesRoundedToPhysicalPixels(scale: scale)
    }
}
