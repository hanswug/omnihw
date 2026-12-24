// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

public enum IPCNewWindowPlace: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case first
    case last
    case left
    case right
    case focused
}

public enum IPCNewWindowJoin: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case newColumn = "new-column"
    case tabbed
    case stacked
}
