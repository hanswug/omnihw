// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

extension WMController {
    static let liftedFloatShare: CGFloat = 0.9
    static let liftedFloatTitleBarClearance: CGFloat = 28

    static func liftedFloatFrame(from tile: CGRect) -> CGRect {
        let width = (tile.width * liftedFloatShare).rounded()
        let height = (tile.height * liftedFloatShare).rounded()
        let topDrop = max(((tile.height - height) / 2).rounded(), liftedFloatTitleBarClearance)
        return CGRect(
            x: (tile.midX - width / 2).rounded(),
            y: tile.maxY - topDrop - height,
            width: width,
            height: height
        )
    }
}
