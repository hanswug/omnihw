// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics

struct NiriPagePosition: Equatable {
    let number: Int
    let count: Int
}

extension NiriLayoutEngine {
    func pagePosition(
        state: ViewportState,
        geometry: NiriSizingGeometry,
        in workspaceId: WorkspaceDescriptor.ID
    ) -> NiriPagePosition? {
        let projected = projectedColumns(in: workspaceId)
        let admitted = projected.indices.filter { !projected[$0].windows.isEmpty }
        guard shrinkToFit, !admitted.isEmpty else { return nil }
        let activeIndex = projectedActiveColumnIndex(state: state, columns: projected, in: workspaceId)
        guard let active = admitted.firstIndex(of: activeIndex) else { return nil }
        let cut = pageCut(
            admitted.map { projected[$0] },
            visibleCount: pageVisibleCount(in: workspaceId),
            geometry: geometry,
            in: workspaceId
        )
        guard let page = cut.page(containing: active) else { return nil }
        return NiriPagePosition(number: page + 1, count: cut.pages.count)
    }
}
