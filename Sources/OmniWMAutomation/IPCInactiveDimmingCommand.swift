// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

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
    case setDarkModeStrength = "set-inactive-dimming-dark-mode-strength"
    case setLightModeStrength = "set-inactive-dimming-light-mode-strength"
}

public enum IPCInactiveDimmingCommand: Equatable, Hashable, Sendable {
    case cycleFocusFeedback
    case setFocusFeedback(IPCFocusFeedbackMode)
    case setDarkModeStrength(Double)
    case setLightModeStrength(Double)

    public var name: IPCInactiveDimmingCommandName {
        switch self {
        case .cycleFocusFeedback: .cycleFocusFeedback
        case .setFocusFeedback: .setFocusFeedback
        case .setDarkModeStrength: .setDarkModeStrength
        case .setLightModeStrength: .setLightModeStrength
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
        case .setDarkModeStrength:
            self = try .setDarkModeStrength(arguments.dimmingStrength())
        case .setLightModeStrength:
            self = try .setLightModeStrength(arguments.dimmingStrength())
        }
    }
}
