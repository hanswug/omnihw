// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import Observation

extension CommandPaletteController {
    var emptyStateSymbol: String {
        selectedMode.symbolName
    }

    var emptyStateText: String {
        searchText.isEmpty ? "No commands available" : "No commands found"
    }

    func prewarmShell(from source: WorkspaceBarManager?) {
        guard !isVisible else {
            deferredShellSource = source
            source?.refreshCommandPaletteAppearance(ifThemeChanged: true)
            return
        }
        deferredShellSource = nil
        if presentation.panel == nil {
            presentation.create(controller: self)
        }
        _ = presentation.prepareShell(from: source, controller: self, checksFiles: true)
    }

    func syncShellContent() {
        presentation.showContent()
        publishShellData()
    }

    func shellData(size: CGSize) -> ShellCommandPaletteData {
        var data = ShellCommandPaletteData()
        data.open = isVisible
        data.expanded = isExpanded
        data.width = Double(size.width)
        data.height = Double(size.height)
        data.mode = selectedMode.rawValue
        data.query = searchText
        data.feedback = actionFeedbackText
        data.browseModes = isExpanded
        let header = shellHeader()
        data.modes = header.modes
        data.placeholder = header.placeholder
        guard data.open else { return data }
        data.actions = header.actions
        commandRows(into: &data, limit: Float(size.height))
        if data.rows.isEmpty, data.state == "results" {
            data.state = "empty"
            data.emptyText = emptyStateText
            data.emptySymbol = emptyStateSymbol
        }
        return data
    }

    private func shellHeader() -> CommandPaletteShellHeader {
        let enabled = enabledModes
        if let cached = shellHeaderCache, cached.mode == selectedMode, cached.enabledModes == enabled {
            return cached
        }
        let header = CommandPaletteShellHeader(
            mode: selectedMode,
            enabledModes: enabled,
            modes: enabled.map { mode in
                let hint = CommandPalettePresentation.modeHint(for: mode, shortcuts: shortcuts)
                return ShellCommandPaletteData.Mode(
                    id: mode.rawValue,
                    title: hint.title,
                    symbol: mode.symbolName,
                    shortcut: hint.shortcut,
                    selected: mode == selectedMode,
                    enabled: true
                )
            },
            placeholder: CommandPalettePresentation.searchPlaceholder(for: selectedMode),
            actions: []
        )
        shellHeaderCache = header
        return header
    }

    private func commandRows(into data: inout ShellCommandPaletteData, limit: Float) {
        let items = filteredCommandItems
        let grouped = searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let selectedID: String? = if case let .command(id)? = selectedItemID { id } else { nil }
        var ids: [String] = []
        ids.reserveCapacity(items.count + (grouped ? Self.shellHeadings.count : 0))
        var selectedIndex: Int?
        for index in items.indices {
            if grouped, Self.startsCategory(items, at: index) {
                ids.append(Self.shellHeading(items[index].spec.category).id)
            }
            if items[index].isLayoutCompatible, items[index].id == selectedID { selectedIndex = ids.count }
            ids.append(items[index].id)
        }
        let range = sliceRows(ids: ids, selectedIndex: selectedIndex, limit: limit, into: &data)
        var position = 0
        for index in items.indices {
            guard position < range.upperBound else { break }
            if grouped, Self.startsCategory(items, at: index) {
                if range.contains(position) { data.rows.append(Self.shellHeading(items[index].spec.category)) }
                position += 1
            }
            if range.contains(position) {
                var row = cachedShellRow(items[index])
                if grouped { row.subtitle = "" }
                row.selected = position == selectedIndex
                data.rows.append(row)
            }
            position += 1
        }
    }

    func sliceRows(
        ids: [String],
        selectedIndex: Int?,
        limit: Float,
        into data: inout ShellCommandPaletteData
    ) -> Range<Int> {
        let follows = presentation.shell?.revealPending(for: selectionScrollRequest) == true
        let slice = presentation.shell?.slice(ids: ids, selected: follows ? selectedIndex : nil, limit: limit)
            ?? CommandPaletteRowWindow.Slice(range: ids.indices, before: 0, after: 0)
        data.selected = selectedIndex.map { ids[$0] } ?? ""
        data.first = slice.range.lowerBound
        data.total = ids.count
        data.before = Double(slice.before)
        data.after = Double(slice.after)
        data.rows.reserveCapacity(slice.range.count)
        return slice.range
    }

    func cachedShellRow(_ item: CommandPaletteCommandItem) -> ShellCommandPaletteData.Row {
        if let row = shellCommandRowCache[item.id] { return row }
        let row = Self.shellRow(item)
        shellCommandRowCache[item.id] = row
        return row
    }

    private static func startsCategory(_ items: [CommandPaletteCommandItem], at index: Int) -> Bool {
        index == items.startIndex || items[index].spec.category != items[index - 1].spec.category
    }

    private static let shellHeadings = Dictionary(
        uniqueKeysWithValues: HotkeyCategory.allCases.map { ($0, makeShellHeading($0)) }
    )

    private static func shellHeading(_ category: HotkeyCategory) -> ShellCommandPaletteData.Row {
        shellHeadings[category] ?? makeShellHeading(category)
    }

    private static func makeShellHeading(_ category: HotkeyCategory) -> ShellCommandPaletteData.Row {
        ShellCommandPaletteData.Row(
            id: "heading-" + category.rawValue,
            kind: .heading,
            title: category.localizedDisplayName,
            subtitle: "",
            icon: .init(app: nil, pid: nil, symbol: nil),
            badges: [],
            marks: [],
            hint: nil,
            hintShortcut: nil,
            selected: false,
            enabled: false
        )
    }

    private static func shellRow(_ item: CommandPaletteCommandItem) -> ShellCommandPaletteData.Row {
        ShellCommandPaletteData.Row(
            id: item.id,
            kind: .command,
            title: item.spec.title,
            subtitle: item.spec.category.localizedDisplayName,
            icon: .init(app: nil, pid: nil, symbol: CommandPaletteMode.commands.symbolName),
            badges: [
                .init(
                    text: item.spec.layoutCompatibility.localizedDisplayName,
                    tone: item.isLayoutCompatible ? .neutral : .warning,
                    symbol: nil
                ),
                .init(text: item.shortcut, tone: item.hasShortcut ? .shortcut : .shortcutMuted, symbol: nil)
            ],
            marks: [],
            hint: nil,
            hintShortcut: nil,
            selected: false,
            enabled: item.isLayoutCompatible
        )
    }

    func publishShellData() {
        shellObservationGeneration &+= 1
        let generation = shellObservationGeneration
        guard let shell = presentation.shell, isVisible else { return }
        let data = withObservationTracking {
            shellData(size: presentation.shellLayoutSize(expanded: isExpanded))
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, shellObservationGeneration == generation else { return }
                publishShellData()
            }
        }
        shell.publish(data, reveal: selectionScrollRequest)
    }

    func performShellCommand(_ command: String) {
        guard isVisible else { return }
        let words = command.split(separator: " ", maxSplits: 1).map(String.init)
        guard let verb = words.first else { return }
        let argument = words.count > 1 ? words[1] : ""
        switch verb {
        case "activate":
            activateShellRow(argument)
        case "mode":
            guard let mode = CommandPaletteMode(rawValue: argument), isModeAvailable(mode) else { return }
            selectMode(mode)
        case "clear":
            searchText = ""
        default:
            return
        }
    }

    private func activateShellRow(_ id: String, trigger: CommandPaletteSelectionTrigger = .primary) {
        guard let selection = shellSelection(for: id) else { return }
        selectedItemID = selection
        selectCurrent(trigger: trigger)
    }

    func shellSelection(for id: String) -> CommandPaletteSelectionID? {
        shellSelectionIndex[id]
    }
}

extension CommandPaletteMode {
    var symbolName: String {
        switch self {
        case .commands: "command"
        }
    }
}

struct CommandPaletteShellHeader {
    let mode: CommandPaletteMode
    let enabledModes: [CommandPaletteMode]
    let modes: [ShellCommandPaletteData.Mode]
    let placeholder: String
    let actions: [ShellCommandPaletteData.Action]
}
