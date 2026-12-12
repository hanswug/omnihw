// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation
import Observation

extension SettingsExport {
    struct CommandPalette: Codable, Equatable {
        var openExpanded = false
    }
}

extension SettingsExport.CommandPalette {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        openExpanded = try container.decodeIfPresent(Bool.self, forKey: .openExpanded) ?? false
    }
}

@MainActor @Observable
final class CommandPaletteSettings {
    private nonisolated static let defaults = SettingsExport.CommandPalette()
    @ObservationIgnored var onChange: (() -> Void)?

    var openExpanded = CommandPaletteSettings.defaults.openExpanded {
        didSet { onChange?() }
    }

    func export() -> SettingsExport.CommandPalette {
        SettingsExport.CommandPalette(openExpanded: openExpanded)
    }

    func apply(_ values: SettingsExport.CommandPalette) {
        openExpanded = values.openExpanded
    }
}
