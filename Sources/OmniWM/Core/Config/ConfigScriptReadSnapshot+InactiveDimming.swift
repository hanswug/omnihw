// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import OmniWMScriptHost

extension WMController {
    func appendScriptInactiveDimming(reads: ConfigScriptReads, to output: inout ConfigScriptSnapshotWriter) {
        guard reads.contains(.inactiveDimming) else { return }
        output.start(tag: UInt8(OMNI_CONFIG_SECTION_INACTIVE_DIMMING))
        let dimming = settings.borders.inactiveWindowDimming
        let flags = settings.borders.focusFeedback == .dim ? UInt8(OMNI_CONFIG_DIMMING_ENABLED) : 0
        _ = output.row {
            $0.flag(flags) && $0.detailValue(dimming.darkModeStrength.bitPattern)
                && $0.detailValue(dimming.lightModeStrength.bitPattern)
        }
        finishScriptList(&output)
    }
}
