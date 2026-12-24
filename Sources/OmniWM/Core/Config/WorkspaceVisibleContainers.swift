// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
import Foundation

struct WorkspaceVisibleContainerCount: MonitorSettingsType {
    let id: UUID
    var monitorName: String
    var monitorDisplayUUID: String?
    var monitorDisplayId: CGDirectDisplayID?
    var count: Int

    init(
        id: UUID = UUID(),
        monitorName: String,
        monitorDisplayUUID: String? = nil,
        monitorDisplayId: CGDirectDisplayID? = nil,
        count: Int
    ) {
        self.id = id
        self.monitorName = monitorName
        self.monitorDisplayUUID = DisplayUUID.canonical(monitorDisplayUUID)
        self.monitorDisplayId = monitorDisplayId
        self.count = count
    }

    init(monitor: Monitor, count: Int) {
        self.init(
            monitorName: monitor.name,
            monitorDisplayUUID: monitor.displayUUID,
            monitorDisplayId: monitor.displayId,
            count: count
        )
    }

    private enum CodingKeys: String, CodingKey {
        case id, monitorName, monitorDisplayUUID, monitorDisplayId, count
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        monitorName = try container.decode(String.self, forKey: .monitorName)
        monitorDisplayUUID = try DisplayUUID.decode(from: container, forKey: .monitorDisplayUUID)
        monitorDisplayId = try container.decodeIfPresent(CGDirectDisplayID.self, forKey: .monitorDisplayId)
        count = try container.decode(Int.self, forKey: .count)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(monitorName, forKey: .monitorName)
        try DisplayUUID.encode(
            monitorDisplayUUID,
            displayId: monitorDisplayId,
            to: &container,
            uuidKey: .monitorDisplayUUID,
            displayIdKey: .monitorDisplayId
        )
        try container.encode(count, forKey: .count)
    }
}

enum WorkspaceVisibleContainers {
    static let counts = 1 ... 5

    static func ownCount(in entries: [WorkspaceVisibleContainerCount]?, on monitor: Monitor) -> Int? {
        guard let entries, let entry = MonitorSettingsStore.get(for: monitor, in: entries) else { return nil }
        return PagesLock.visibleContainerCount(entry.count.clamped(to: counts))
    }

    static func setting(
        _ count: Int,
        on monitor: Monitor,
        in entries: [WorkspaceVisibleContainerCount]?
    ) -> [WorkspaceVisibleContainerCount] {
        var updated = entries ?? []
        var entry = MonitorSettingsStore.get(for: monitor, in: updated)
            ?? WorkspaceVisibleContainerCount(monitor: monitor, count: count)
        entry.count = count
        MonitorSettingsStore.update(entry, for: monitor, in: &updated)
        return updated
    }

    static func removing(
        _ entry: WorkspaceVisibleContainerCount,
        from entries: [WorkspaceVisibleContainerCount]?
    ) -> [WorkspaceVisibleContainerCount]? {
        let remaining = (entries ?? []).filter { $0.id != entry.id }
        return remaining.isEmpty ? nil : remaining
    }
}

struct WorkspaceVisibleContainersIndex {
    var revision: UInt64 = .max
    var entries: [String: [WorkspaceVisibleContainerCount]] = [:]
    var newWindows: [String: [WorkspaceNewWindows]] = [:]
}

extension ResolvedNiriSettings {
    func with(visibleContainerCount count: Int) -> ResolvedNiriSettings {
        ResolvedNiriSettings(
            visibleContainerCount: count,
            defaultContainerPrimarySpan: defaultContainerPrimarySpan,
            centerFocusedColumn: centerFocusedColumn,
            alwaysCenterSingleColumn: alwaysCenterSingleColumn,
            singleWindowFit: singleWindowFit,
            infiniteLoop: infiniteLoop,
            edgeOverscroll: edgeOverscroll,
            edgePeekShare: edgePeekShare,
            fitsVisibleContainerCount: fitsVisibleContainerCount,
            opensNewWindowsAtAppWidth: opensNewWindowsAtAppWidth
        )
    }
}
