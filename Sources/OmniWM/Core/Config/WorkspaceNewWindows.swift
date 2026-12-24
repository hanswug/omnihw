// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
import Foundation
import OmniWMAutomation

struct NewWindowRule: Equatable, Sendable {
    static let standard = NewWindowRule()

    var place = IPCNewWindowPlace.last
    var join = IPCNewWindowJoin.newColumn
    var joinsWhenFull = false

    var effectiveJoin: IPCNewWindowJoin {
        joinsWhenFull && join == .newColumn ? .tabbed : join
    }

    func join(columnCount: Int, visibleCount: Int) -> IPCNewWindowJoin {
        joinsWhenFull && columnCount < visibleCount ? .newColumn : effectiveJoin
    }

    var selectableJoins: [IPCNewWindowJoin] {
        joinsWhenFull ? [.tabbed, .stacked] : IPCNewWindowJoin.allCases
    }

    func with(place: IPCNewWindowPlace) -> NewWindowRule {
        var copy = self
        copy.place = place
        return copy
    }

    func with(join: IPCNewWindowJoin) -> NewWindowRule {
        guard selectableJoins.contains(join) else { return self }
        var copy = self
        copy.join = join
        return copy
    }

    func watching(_ isOn: Bool, startingWith join: IPCNewWindowJoin) -> NewWindowRule {
        NewWindowRule(place: place, join: isOn ? join : .newColumn, joinsWhenFull: isOn)
    }
}

struct WorkspaceNewWindows: MonitorSettingsType {
    let id: UUID
    var monitorName: String
    var monitorDisplayUUID: String?
    var monitorDisplayId: CGDirectDisplayID?
    var rule: NewWindowRule

    init(monitor: Monitor, rule: NewWindowRule) {
        id = UUID()
        monitorName = monitor.name
        monitorDisplayUUID = DisplayUUID.canonical(monitor.displayUUID)
        monitorDisplayId = monitor.displayId
        self.rule = rule
    }

    private enum CodingKeys: String, CodingKey {
        case id, monitorName, monitorDisplayUUID, monitorDisplayId, joinWhenFull
        case place = "where"
        case join = "how"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        monitorName = try container.decode(String.self, forKey: .monitorName)
        monitorDisplayUUID = try DisplayUUID.decode(from: container, forKey: .monitorDisplayUUID)
        monitorDisplayId = try container.decodeIfPresent(CGDirectDisplayID.self, forKey: .monitorDisplayId)
        rule = try NewWindowRule(
            place: container.decode(IPCNewWindowPlace.self, forKey: .place),
            join: container.decode(IPCNewWindowJoin.self, forKey: .join),
            joinsWhenFull: container.decode(Bool.self, forKey: .joinWhenFull)
        )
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
        try container.encode(rule.place, forKey: .place)
        try container.encode(rule.join, forKey: .join)
        try container.encode(rule.joinsWhenFull, forKey: .joinWhenFull)
    }
}

extension WorkspaceNewWindows {
    static func rule(in entries: [WorkspaceNewWindows]?, on monitor: Monitor) -> NewWindowRule? {
        guard let entries else { return nil }
        return MonitorSettingsStore.get(for: monitor, in: entries)?.rule
    }

    static func setting(
        _ rule: NewWindowRule,
        on monitor: Monitor,
        in entries: [WorkspaceNewWindows]?
    ) -> [WorkspaceNewWindows]? {
        var updated = entries ?? []
        guard rule != .standard else {
            guard let entry = MonitorSettingsStore.get(for: monitor, in: updated) else { return entries }
            return removing(entry, from: updated)
        }
        var entry = MonitorSettingsStore.get(for: monitor, in: updated) ?? WorkspaceNewWindows(
            monitor: monitor,
            rule: rule
        )
        entry.rule = rule
        MonitorSettingsStore.update(entry, for: monitor, in: &updated)
        return updated
    }

    static func removing(_ entry: WorkspaceNewWindows, from entries: [WorkspaceNewWindows]?) -> [WorkspaceNewWindows]? {
        let remaining = (entries ?? []).filter { $0.id != entry.id }
        return remaining.isEmpty ? nil : remaining
    }
}
