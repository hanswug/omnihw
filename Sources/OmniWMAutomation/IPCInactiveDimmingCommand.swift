// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

public enum IPCInactiveDimmingDirection: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case dark
    case light
}

public enum IPCFocusFeedbackMode: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case border
    case dim
    case off
}

public enum IPCInactiveDimmingStrength {
    public static let range: ClosedRange<Double> = 0 ... 1
}

public enum IPCInactiveDimmingCommandName: String, CaseIterable, Hashable, Sendable {
    case cycleFocusFeedback = "cycle-focus-feedback"
    case setFocusFeedback = "set-focus-feedback"
    case setDirection = "set-inactive-dimming-direction"
    case setStrength = "set-inactive-dimming-strength"
}

public enum IPCInactiveDimmingCommand: Equatable, Hashable, Sendable {
    case cycleFocusFeedback
    case setFocusFeedback(IPCFocusFeedbackMode)
    case setDirection(IPCInactiveDimmingDirection)
    case setStrength(Double)

    public var name: IPCInactiveDimmingCommandName {
        switch self {
        case .cycleFocusFeedback: .cycleFocusFeedback
        case .setFocusFeedback: .setFocusFeedback
        case .setDirection: .setDirection
        case .setStrength: .setStrength
        }
    }

    init(name: IPCInactiveDimmingCommandName, arguments: borrowing IPCCommandArgumentSource)
        throws(IPCCommandRequestConstructionError)
    {
        switch name {
        case .cycleFocusFeedback:
            self = try arguments.requireNoArguments(.cycleFocusFeedback)
        case .setFocusFeedback:
            self = try .setFocusFeedback(arguments.focusFeedbackMode())
        case .setDirection:
            self = try .setDirection(arguments.dimmingDirection())
        case .setStrength:
            self = try .setStrength(arguments.dimmingStrength())
        }
    }
}
