// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import OmniWMAutomation

extension IPCWorkspaceLayoutCommand {
    func encodeArguments(to writer: inout IPCCommandArgumentWriter) throws {
        switch self {
        case let .set(layout):
            try writer.encode(layout: layout)
        case let .setPadding(position):
            try writer.encode(integer: position, field: .paddingPosition)
        case let .setNewWindowPlace(place):
            try writer.encode(newWindowPlace: place)
        case let .setNewWindowJoin(join):
            try writer.encode(newWindowJoin: join)
        case .toggle,
             .cyclePadding,
             .cycleNewWindowPlace,
             .cycleNewWindowJoin,
             .toggleJoinWhenVCFull:
            break
        }
    }
}
