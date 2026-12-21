// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import SwiftUI

struct ScratchpadSettingsSection: View {
    @Bindable var settings: SettingsStore

    private typealias Move = SettingsExport.ScratchpadAutoMove

    var body: some View {
        Section {
            Toggle(isOn: $settings.scratchpadAutoHide) {
                Text(verbatim: "Hide When a Tiled Window Takes Focus")
            }
            .id("Hide When a Tiled Window Takes Focus")
            .settingsField(.scratchpadsAutoHide)
            SettingsCaption(
                "A shown scratchpad hides again when you focus a tiled window. Floating windows, workspace switches and recovery focus leave it open."
            )
            Toggle(isOn: $settings.scratchpadAutoMove) {
                Text(verbatim: "Auto Move Scratchpads")
            }
            .id("Auto Move Scratchpads")
            .settingsField(.scratchpadsAutoMove)
            slotGrid
                .disabled(!settings.scratchpadAutoMove)
            SettingsCaption(
                "Each time a scratchpad is shown, its windows are placed by the slot's row. Horizontal and Vertical put them against an edge or in the middle of the workspace's area; Off (Keep) leaves that direction as it is. Without Outer Gaps the area ignores the margins and the padding preset, so a scratchpad can sit in the space a preset keeps free. Auto-fit gives each window the share of the area it had when you last hid it, so it scales between displays and presets. Several windows cascade one title bar apart, the one you used last on top."
            )
        } header: {
            Text(verbatim: "Scratchpads")
        }
    }

    private var slotGrid: some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
            GridRow {
                Text(verbatim: "Slot")
                Text(verbatim: "Horizontal")
                Text(verbatim: "Vertical")
                Text(verbatim: "Outer Gaps").gridColumnAlignment(.center)
                Text(verbatim: "Auto-fit").gridColumnAlignment(.center)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            ForEach(Array(ScratchpadIndex.range), id: \.self) { slot in
                slotRow(slot)
            }
        }
    }

    private func slotRow(_ slot: Int) -> some View {
        let row = String(slot)
        return GridRow {
            Text(verbatim: settings.scratchpadLabel(for: slot) ?? "Slot \(slot)")
            Picker(selection: binding(slot, \.horizontal)) {
                ForEach(Move.Horizontal.allCases, id: \.self) { value in
                    Text(verbatim: Self.title(value)).tag(value)
                }
            } label: {
                Text(verbatim: "Horizontal")
            }
            .labelsHidden()
            .fixedSize()
            .settingsField(.scratchpadsAutoMoveSlots, row: row, leaf: "horizontal")
            Picker(selection: binding(slot, \.vertical)) {
                ForEach(Move.Vertical.allCases, id: \.self) { value in
                    Text(verbatim: Self.title(value)).tag(value)
                }
            } label: {
                Text(verbatim: "Vertical")
            }
            .labelsHidden()
            .fixedSize()
            .settingsField(.scratchpadsAutoMoveSlots, row: row, leaf: "vertical")
            Toggle(isOn: binding(slot, \.outerGaps)) {
                Text(verbatim: "Outer Gaps")
            }
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
            .disabled(!settings.scratchpadAutoMove(for: slot).acts)
            .gridColumnAlignment(.center)
            .settingsField(.scratchpadsAutoMoveSlots, row: row, leaf: "outerGaps")
            Toggle(isOn: binding(slot, \.autoFit)) {
                Text(verbatim: "Auto-fit")
            }
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
            .gridColumnAlignment(.center)
            .settingsField(.scratchpadsAutoMoveSlots, row: row, leaf: "autoFit")
        }
        .id("Auto Move Slot \(slot)")
    }

    private func binding<Value>(_ slot: Int, _ keyPath: WritableKeyPath<Move, Value>) -> Binding<Value> {
        Binding(
            get: { settings.scratchpadAutoMove(for: slot)[keyPath: keyPath] },
            set: { value in
                var move = settings.scratchpadAutoMove(for: slot)
                move[keyPath: keyPath] = value
                settings.setScratchpadAutoMove(move)
            }
        )
    }

    private static func title(_ value: Move.Horizontal) -> String {
        switch value {
        case .left: "Left"
        case .middle: "Middle"
        case .right: "Right"
        case .keep: "Off (Keep)"
        }
    }

    private static func title(_ value: Move.Vertical) -> String {
        switch value {
        case .top: "Top"
        case .middle: "Middle"
        case .bottom: "Bottom"
        case .keep: "Off (Keep)"
        }
    }
}
