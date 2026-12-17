// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import Foundation

extension SettingsExport {
    struct CenterFloatingWindow: Codable, Equatable {
        static let percentRange: ClosedRange<Double> = 10 ... 100
        static let defaultPercent: Double = 60

        var widthPercent = defaultPercent
        var heightPercent = defaultPercent
        var newWindows = false

        init(widthPercent: Double = defaultPercent, heightPercent: Double = defaultPercent, newWindows: Bool = false) {
            self.widthPercent = Self.clamped(widthPercent)
            self.heightPercent = Self.clamped(heightPercent)
            self.newWindows = newWindows
        }

        static func clamped(_ percent: Double) -> Double {
            guard percent.isFinite else { return defaultPercent }
            return min(max(percent, percentRange.lowerBound), percentRange.upperBound)
        }
    }
}

extension SettingsExport.CenterFloatingWindow {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            widthPercent: try container.decodeIfPresent(Double.self, forKey: .widthPercent) ?? Self.defaultPercent,
            heightPercent: try container.decodeIfPresent(Double.self, forKey: .heightPercent) ?? Self.defaultPercent,
            newWindows: try container.decodeIfPresent(Bool.self, forKey: .newWindows) ?? false
        )
    }
}
