// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

struct NiriPageCut: Equatable {
    let pages: [Range<Int>]

    init(
        minimumSpans: [CGFloat],
        visibleCount: Int,
        workingSpan: CGFloat,
        gap: CGFloat,
        tolerance: CGFloat = 0
    ) {
        let capacity = max(visibleCount, 1)
        var pages: [Range<Int>] = []
        var start = 0
        while start < minimumSpans.count {
            var end = start + 1
            var used = minimumSpans[start] + 2 * gap
            while end < minimumSpans.count, end - start < capacity {
                let next = used + minimumSpans[end] + gap
                guard next <= workingSpan + tolerance else { break }
                used = next
                end += 1
            }
            pages.append(start ..< end)
            start = end
        }
        self.pages = pages
    }

    static func widthFloor(workingSpan: CGFloat, visibleCount: Int, gap: CGFloat) -> CGFloat {
        let count = max(visibleCount, 1)
        return max(0, (workingSpan - CGFloat(count + 1) * gap) / CGFloat(count) / 4)
    }

    func page(containing column: Int) -> Int? {
        pages.firstIndex { $0.contains(column) }
    }
}
