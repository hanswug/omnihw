// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import CoreGraphics
import Foundation

struct WorkspacePaddingPreset: Codable, Equatable {
    var name: String
    var displays: [WorkspacePaddingDisplayValues]

    init(name: String, displays: [WorkspacePaddingDisplayValues] = []) {
        self.name = name
        self.displays = displays
    }

    func values(for monitor: Monitor) -> WorkspacePaddingDisplayValues? {
        MonitorSettingsStore.get(for: monitor, in: displays)
    }
}

struct WorkspacePaddingDisplayValues: MonitorSettingsType {
    let id: UUID
    var monitorName: String
    var monitorDisplayUUID: String?
    var monitorDisplayId: CGDirectDisplayID?
    var left: Double
    var right: Double
    var top: Double
    var bottom: Double

    init(
        id: UUID = UUID(),
        monitorName: String,
        monitorDisplayUUID: String? = nil,
        monitorDisplayId: CGDirectDisplayID? = nil,
        left: Double = 0,
        right: Double = 0,
        top: Double = 0,
        bottom: Double = 0
    ) {
        self.id = id
        self.monitorName = monitorName
        self.monitorDisplayUUID = DisplayUUID.canonical(monitorDisplayUUID)
        self.monitorDisplayId = monitorDisplayId
        self.left = left
        self.right = right
        self.top = top
        self.bottom = bottom
    }

    private enum CodingKeys: String, CodingKey {
        case id, monitorName, monitorDisplayUUID, monitorDisplayId
        case left, right, top, bottom
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        monitorName = try container.decode(String.self, forKey: .monitorName)
        monitorDisplayUUID = try DisplayUUID.decode(from: container, forKey: .monitorDisplayUUID)
        monitorDisplayId = try container.decodeIfPresent(CGDirectDisplayID.self, forKey: .monitorDisplayId)
        left = try container.decodeIfPresent(Double.self, forKey: .left) ?? 0
        right = try container.decodeIfPresent(Double.self, forKey: .right) ?? 0
        top = try container.decodeIfPresent(Double.self, forKey: .top) ?? 0
        bottom = try container.decodeIfPresent(Double.self, forKey: .bottom) ?? 0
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
        try container.encode(left, forKey: .left)
        try container.encode(right, forKey: .right)
        try container.encode(top, forKey: .top)
        try container.encode(bottom, forKey: .bottom)
    }
}

enum WorkspacePaddingPresetEdits {
    static func nextName(in presets: [WorkspacePaddingPreset]) -> String {
        let taken = Set(presets.map(\.name))
        var number = presets.count + 1
        while taken.contains("Preset \(number)") {
            number += 1
        }
        return "Preset \(number)"
    }

    @discardableResult
    static func rename(
        _ oldName: String,
        to newName: String,
        presets: inout [WorkspacePaddingPreset],
        workspaces: inout [WorkspaceConfiguration]
    ) -> Bool {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !presets.contains(where: { $0.name == name }),
              let index = presets.firstIndex(where: { $0.name == oldName })
        else { return false }
        presets[index].name = name
        workspaces = workspaces.map { $0.padding == oldName ? $0.with(padding: name) : $0 }
        return true
    }

    static func remove(
        at index: Int,
        presets: inout [WorkspacePaddingPreset],
        workspaces: inout [WorkspaceConfiguration]
    ) {
        let name = presets.remove(at: index).name
        guard !presets.contains(where: { $0.name == name }) else { return }
        workspaces = workspaces.map { $0.padding == name ? $0.with(padding: nil) : $0 }
    }
}
