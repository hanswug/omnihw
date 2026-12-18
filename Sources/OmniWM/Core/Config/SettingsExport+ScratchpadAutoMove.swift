// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

enum ScratchpadMoveHorizontal: String, Codable, CaseIterable {
    case left, middle, right, keep
}

enum ScratchpadMoveVertical: String, Codable, CaseIterable {
    case top, middle, bottom, keep
}

extension SettingsExport {
    struct ScratchpadAutoMove: Codable, Equatable {
        typealias Horizontal = ScratchpadMoveHorizontal
        typealias Vertical = ScratchpadMoveVertical

        var slot: Int
        var horizontal = Horizontal.middle
        var vertical = Vertical.middle
        var outerGaps = true
        var autoFit = true

        var moves: Bool {
            horizontal != .keep || vertical != .keep
        }

        var acts: Bool {
            moves || autoFit
        }

        var isDefault: Bool {
            self == Self(slot: slot)
        }
    }
}

extension SettingsExport.ScratchpadAutoMove {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        slot = try container.decode(Int.self, forKey: .slot)
        horizontal = try container.decodeIfPresent(Horizontal.self, forKey: .horizontal) ?? .middle
        vertical = try container.decodeIfPresent(Vertical.self, forKey: .vertical) ?? .middle
        outerGaps = try container.decodeIfPresent(Bool.self, forKey: .outerGaps) ?? true
        autoFit = try container.decodeIfPresent(Bool.self, forKey: .autoFit) ?? true
    }
}

extension SettingsStore {
    func scratchpadsExport() -> SettingsExport.Scratchpads {
        SettingsExport.Scratchpads(
            labels: scratchpadLabels,
            autoHide: scratchpadAutoHide,
            autoMove: scratchpadAutoMove,
            autoMoveSlots: scratchpadAutoMoveSlots
        )
    }

    func scratchpadAutoMove(for slot: Int) -> SettingsExport.ScratchpadAutoMove {
        scratchpadAutoMoveSlots.first { $0.slot == slot } ?? .init(slot: slot)
    }

    func setScratchpadAutoMove(_ value: SettingsExport.ScratchpadAutoMove) {
        scratchpadAutoMoveSlots = Self.normalizedScratchpadAutoMoveSlots(
            scratchpadAutoMoveSlots.filter { $0.slot != value.slot } + [value]
        )
    }

    static func normalizedScratchpadAutoMoveSlots(
        _ slots: [SettingsExport.ScratchpadAutoMove]
    ) -> [SettingsExport.ScratchpadAutoMove] {
        var bySlot: [Int: SettingsExport.ScratchpadAutoMove] = [:]
        for entry in slots where ScratchpadIndex.range.contains(entry.slot) {
            bySlot[entry.slot] = entry
        }
        return bySlot.values.filter { !$0.isDefault }.sorted { $0.slot < $1.slot }
    }
}
