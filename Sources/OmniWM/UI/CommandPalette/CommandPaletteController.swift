// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

import AppKit
import ApplicationServices
import Carbon
import Observation

@MainActor
@Observable
final class CommandPaletteController: NSObject, NSWindowDelegate {
    private(set) var isVisible = false
    private(set) var isExpanded = false
    var actionFeedbackText: String?
    var searchText = "" {
        didSet {
            if searchText != oldValue { actionFeedbackText = nil }
            filterInputDidChange()
            if !searchText.isEmpty {
                expandResults()
            }
        }
    }

    var selectedMode: CommandPaletteMode = .commands {
        didSet { if selectedMode != oldValue { activateSelectedMode() } }
    }

    var selectedItemID: CommandPaletteSelectionID? {
        didSet {
            if selectedItemID != oldValue {
                actionFeedbackText = nil
            }
        }
    }

    private(set) var commandItems: [CommandPaletteCommandItem] = [] {
        didSet {
            shellCommandRowCache.removeAll(keepingCapacity: true)
            filterInputDidChange()
        }
    }

    private(set) var filteredItems = CommandPaletteFilteredItems.commands([])

    var selectionScrollRequest = 0

    let environment: CommandPaletteEnvironment
    let presentation: CommandPalettePanel
    private var eventMonitor: Any?

    weak var wmController: WMController?
    let focusSession: CommandPaletteFocusSession
    let actionExecutor: CommandPaletteActionExecutor
    private var isProgrammaticDismiss = false
    var isPresentingModalPrompt = false
    @ObservationIgnored var shellObservationGeneration = 0
    @ObservationIgnored var shellCommandRowCache: [String: ShellCommandPaletteData.Row] = [:]
    @ObservationIgnored let nativeMenu = CommandPaletteNativeMenu()
    @ObservationIgnored var shellRowKeys: [CommandPaletteSelectionID: String] = [:]
    @ObservationIgnored var shellSelectionIndex: [String: CommandPaletteSelectionID] = [:]
    @ObservationIgnored var shortcuts: PresentationShortcuts = .defaults
    @ObservationIgnored var shellHeaderCache: CommandPaletteShellHeader?
    @ObservationIgnored var shellDesktopFocus: UInt64?
    @ObservationIgnored weak var deferredShellSource: WorkspaceBarManager?

    enum DismissReason {
        case cancel
        case selection
        case deactivation
        case superseded
        case failure
    }

    init(
        motionPolicy: MotionPolicy,
        environment: CommandPaletteEnvironment = .init(),
        ownedWindowRegistry: OwnedWindowRegistry = .shared
    ) {
        self.environment = environment
        let focusSession = CommandPaletteFocusSession(environment: environment)
        self.focusSession = focusSession
        actionExecutor = CommandPaletteActionExecutor(environment: environment, focusSession: focusSession)
        presentation = CommandPalettePanel(motionPolicy: motionPolicy, ownedWindowRegistry: ownedWindowRegistry)
        super.init()
    }

    func toggle(wmController: WMController, mode: CommandPaletteMode? = nil) {
        guard isVisible else {
            show(wmController: wmController, mode: mode)
            return
        }
        if let mode, mode != selectedMode {
            selectedMode = mode
        } else {
            dismiss(reason: .cancel)
        }
    }

    func show(wmController: WMController, mode: CommandPaletteMode? = nil) {
        actionExecutor.cancelPendingCommand()
        if isVisible {
            dismiss(reason: .superseded)
        }

        guard let initialMode = beginFocusSession(wmController: wmController, requestedMode: mode) else { return }
        CommandPaletteSearch.observeCommandItems(from: wmController) { [weak self] in self?.commandItems = $0 }
        searchText = ""
        selectedItemID = nil

        guard let panel = preparePresentation(wmController) else { return }
        presentation.shell?.beginSession()

        presentation.position(panel)
        isExpanded = false

        selectedMode = initialMode
        if mode != nil { wmController.settings.commandPaletteLastMode = initialMode }

        installEventMonitor()

        isVisible = true
        claimPaletteInput(wmController)
        updateSelectionAfterFilterChange()
        syncShellContent()
        panel.orderFrontRegardless()
        panel.makeKey()
        presentation.reveal(panel)

        if wmController.settings.commandPalette.openExpanded { expandResults() }
    }

    private func preparePresentation(_ wmController: WMController) -> NSPanel? {
        if presentation.panel == nil {
            presentation.create(controller: self)
        }
        guard presentation.prepareShell(from: wmController.workspaceBarManager, controller: self, checksFiles: false)
        else {
            dismiss(reason: .failure)
            return nil
        }
        return presentation.panel
    }

    func activateSelectedMode() {
        presentation.shell?.beginSession()
        refreshFilteredItems()
        selectedItemID = nil
        expandResults()
        wmController?.settings.commandPaletteLastMode = selectedMode
        updateSelectionAfterFilterChange()
        if isVisible { syncShellContent() }
    }

    func filterInputDidChange() {
        refreshFilteredItems()
        updateSelectionAfterFilterChange()
    }

    private func refreshFilteredItems() {
        filteredItems = .commands(CommandPaletteSearch.filterCommandItems(commandItems, query: searchText))
    }
}

extension CommandPaletteController {
    func expandResults() {
        guard isVisible, !isExpanded, let panel = presentation.panel else { return }
        isExpanded = true
        presentation.expand(panel)
    }

    func dismiss(reason: DismissReason) {
        let wasVisible = isVisible
        if reason == .failure { deferredShellSource = nil }
        nativeMenu.cancel()
        removeEventMonitor()
        isVisible = false
        if let wmController {
            releasePaletteSession(wmController)
        }
        if let shell = presentation.shell {
            shell.publish(shellData(size: presentation.shellLayoutSize(expanded: false)))
            shell.setVisible(false)
        }

        var defersContentClear = false
        if let panel = presentation.panel {
            presentation.rememberPlacement(panel, expanded: isExpanded)
            isProgrammaticDismiss = true
            if case .cancel = reason, presentation.animatesPresentation {
                defersContentClear = true
                isExpanded = false
                presentation.dismiss(panel) { [weak self] in
                    self?.clearPresentedContent()
                }
            } else {
                panel.orderOut(nil)
                isExpanded = false
            }
            isProgrammaticDismiss = false
        }

        let restoresFocus = reason == .cancel || (reason == .failure && wasVisible)
        let restoreTarget = restoresFocus ? focusSession.restoreFocusTarget : nil

        focusSession.clear()
        wmController = nil
        if !defersContentClear {
            clearPresentedContent()
        }

        if let restoreTarget {
            _ = focusSession.focus(target: restoreTarget)
        }
    }

    private func claimPaletteInput(_ wmController: WMController) {
        wmController.focusPolicyEngine.beginLease(owner: .commandPalette, reason: "command_palette", duration: nil)
        updatePaletteShortcuts(for: wmController)
    }

    private func releasePaletteSession(_ wmController: WMController) {
        wmController.configScript?.onCommandsChanged = nil
        wmController.focusPolicyEngine.endLease(owner: .commandPalette)
        wmController.hotkeys.setPaletteShortcutChords([])
    }

    private func clearPresentedContent() {
        actionFeedbackText = nil
        searchText = ""
        selectedItemID = nil
        commandItems = []
        shellRowKeys.removeAll(keepingCapacity: true)
        if let source = deferredShellSource {
            prewarmShell(from: source)
        }
    }

    private func installEventMonitor() {
        removeEventMonitor()
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            guard let self, isVisible else { return event }
            guard handlesLocalKey(event) else { return event }
            return handleKeyDown(event) ? nil : event
        }
    }

    func handlesLocalKey(_ event: NSEvent) -> Bool {
        !isPresentingModalPrompt && !nativeMenu.isTracking
            && (shellDesktopFocus == nil || event.window === presentation.panel)
    }

    private func removeEventMonitor() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    func restoreKeyWindowAfterModalPrompt() {
        if isVisible {
            presentation.panel?.makeKey()
        }
    }
}

extension CommandPaletteController {
    func windowDidChangeBackingProperties(_: Notification) {
        guard let panel = presentation.panel else { return }
        presentation.backingPropertiesChanged(panel)
        if isVisible { publishShellData() }
    }

    func windowDidResize(_: Notification) {
        guard isVisible, let panel = presentation.panel else { return }
        presentation.liveResized(panel, expanded: isExpanded)
        publishShellData()
    }

    func windowDidResignKey(_: Notification) {
        guard isVisible, !isProgrammaticDismiss, !isPresentingModalPrompt,
              !nativeMenu.isTracking, shellDesktopFocus == nil
        else {
            return
        }
        dismiss(reason: .deactivation)
    }
}
