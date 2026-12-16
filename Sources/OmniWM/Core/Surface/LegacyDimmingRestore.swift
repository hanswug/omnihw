// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

@MainActor
enum LegacyDimmingRestore {
    static func run(_ journal: RuntimeStateStore) {
        let ids = journal.inactiveDimmingRecords.map(\.windowId)
        guard !ids.isEmpty else { return }
        if let setBrightness = SkyLight.shared.surfaces.setWindowListBrightness {
            let levels = [Float](repeating: 0, count: ids.count)
            let connection = SkyLight.shared.connections.mainConnectionID()
            ids.withUnsafeBufferPointer { windows in
                levels.withUnsafeBufferPointer { brightness in
                    _ = setBrightness(connection, windows.baseAddress!, brightness.baseAddress!, ids.count)
                }
            }
        }
        journal.inactiveDimmingRecords = []
    }
}
