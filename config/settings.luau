--!strict
local settings: OmniWMSettings = {
    appRules = {
        {
            bundleId = "com.mitchellh.ghostty",
            id = "7876C9EF-437E-4D4F-9C27-B1B02F4AABCE",
            minHeight = 48,
            minWidth = 90,
        },
        {
            axRole = "AXWindow",
            axSubrole = "AXStandardWindow",
            bundleId = "com.apple.finder",
            id = "CE009EF9-AD44-415E-B656-68B06C9CB73F",
            layout = "float",
            scratchpad = 1,
        },
        {
            axRole = "AXWindow",
            axSubrole = "AXStandardWindow",
            bundleId = "md.obsidian",
            id = "C30A3896-0850-4DC6-B0E4-0E5A50522ADA",
            layout = "float",
            titleRegex = "^Settings|Community",
        },
        {
            bundleId = "com.aone.keka",
            id = "6792F4EB-FB0E-4C41-BE95-93744DB497A3",
            layout = "float",
        },
    },
    appearance = {
        tabRailAppIcons = true,
        tabRailMode = "overlay",
    },
    borders = {
        color = {
            alpha = 1,
            blue = 0.0011575462995097041,
            green = 0.7197834253311157,
            red = 0.9999811053276062,
        },
        floatingColor = {
            alpha = 0.9995117188,
            blue = 0.9998822808265686,
            green = 0.4001661241054535,
            red = 0,
        },
        focusFeedback = "border",
        width = 2,
        glow = {
            enabled = true,
            opacity = 0.6000000000000001,
            radius = 4,
        },
        gradient = {
            direction = "topLeftToBottomRight",
            enabled = false,
            ["end"] = {
                alpha = 1,
                blue = 0.5726861358,
                green = 0.1280144453,
                red = 0.5791940689,
            },
            start = {
                alpha = 1,
                blue = 0.9998065829277039,
                green = 0.3999360501766205,
                red = 0.00015810683544259518,
            },
        },
        inactiveWindowDimming = {
            darkModeStrength = 0.8,
            lightModeStrength = 0.5,
        },
        aboveWindows = false,
    },
    commandPalette = {},
    dwindle = {
        defaultSplitRatio = 1,
        moveToRootStable = true,
        singleWindowFit = "fill",
        smartSplit = false,
        splitWidthMultiplier = 1,
        useGlobalGaps = true,
    },
    focus = {
        clickFocusWithoutScrolling = false,
        crossesMonitorAtEdge = false,
        edgeNavigationInterval = 1.5,
        followsMouse = false,
        followsMouseOnlyFullyVisible = false,
        followsWindowToMonitor = false,
        lockModifier = "off",
        moveCrossesMonitorAtEdge = false,
        moveMouseToFocusedWindow = false,
        raiseOnMouseFocus = false,
    },
    gaps = {
        fullscreenUsesOuterGaps = true,
        outer = {
            bottom = 0,
            left = 0,
            right = 0,
            top = 0,
        },
        size = 8,
    },
    general = {
        animationSpeed = 1,
        animationsEnabled = true,
        defaultLayoutType = "niri",
        hotkeysEnabled = true,
        hyperKeyModifiers = "Control+Option+Shift+Command",
        ipcEnabled = true,
        slideWorkspaceSwitches = false,
        systemHyperTrigger = "None",
        workspaceAutoBackAndForth = false,
        workspaceSwitchWrapAround = true,
        showSecureInputExplanation = false,
        restoreReopenedAppWindows = false,
    },
    gestures = {
        dwindleGroupDragAcrossDisplays = "group",
        fingerCount = 3,
        invertDirection = true,
        mouseWheelSensitivity = 1,
        overviewGestureEnabled = false,
        overviewGestureFingerCount = 4,
        scrollEnabled = true,
        scrollModifierKey = "optionShift",
        scrollSensitivity = 5,
        trackpadScrollStyle = "snap",
        windowGestureSensitivity = 1,
        windowMoveEnabled = false,
        windowMoveFingerCount = 4,
        windowMoveSensitivity = 2,
        windowResizeEnabled = false,
        windowResizeFingerCount = 3,
        workspaceSwipeAxis = "vertical",
        workspaceSwipeEdgeBehavior = "cycle",
        workspaceSwipeEnabled = false,
        workspaceSwipeFingerCount = 3,
    },
    hiddenBar = {
        enabled = false,
        hiddenBundleIDs = {},
        rehideIntervalSeconds = 5,
    },
    hotkeys = {
        {
            binding = "Hyper+1",
            id = "toggleScratchpad.1",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.1",
        },
        {
            binding = "Hyper+2",
            id = "toggleScratchpad.2",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.2",
        },
        {
            binding = "Hyper+3",
            id = "toggleScratchpad.3",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.3",
        },
        {
            binding = "Hyper+4",
            id = "toggleScratchpad.4",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.4",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.5",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.5",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.6",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.6",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.7",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.7",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.8",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.8",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.9",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.9",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.10",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.10",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.0",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.0",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.1",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.1",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.2",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.2",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.3",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.3",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.4",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.4",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.5",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.5",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.6",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.6",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.7",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.7",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.8",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspace.8",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.1",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.1",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.2",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.2",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.3",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.3",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.4",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.4",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.5",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.5",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.6",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.6",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.7",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.7",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.8",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.8",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.9",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.9",
        },
        {
            binding = "Unassigned",
            id = "workspaceBackAndForth",
        },
        {
            binding = "Control+Right Arrow",
            id = "switchWorkspace.next",
        },
        {
            binding = "Control+Left Arrow",
            id = "switchWorkspace.previous",
        },
        {
            binding = "Control+Option+H",
            id = "focus.left",
        },
        {
            binding = "Control+Option+J",
            id = "focus.down",
        },
        {
            binding = "Control+Option+K",
            id = "focus.up",
        },
        {
            binding = "Control+Option+L",
            id = "focus.right",
        },
        {
            binding = "Unassigned",
            id = "focusPrevious",
        },
        {
            binding = "Unassigned",
            id = "focusDownOrLeft",
        },
        {
            binding = "Unassigned",
            id = "focusUpOrRight",
        },
        {
            binding = "Unassigned",
            id = "focusWindowTop",
        },
        {
            binding = "Unassigned",
            id = "focusWindowBottom",
        },
        {
            binding = "Unassigned",
            id = "focusWindowDownOrTop",
        },
        {
            binding = "Unassigned",
            id = "focusWindowUpOrBottom",
        },
        {
            binding = "Unassigned",
            id = "focusWindowOrWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "focusWindowOrWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "centerColumn",
        },
        {
            binding = "Unassigned",
            id = "centerVisibleColumns",
        },
        {
            binding = "Control+Option+Left Arrow",
            id = "moveWindowToWorkspaceUp",
        },
        {
            binding = "Control+Option+Right Arrow",
            id = "moveWindowToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.0",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.1",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.2",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.3",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.4",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.5",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.6",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.7",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.8",
        },
        {
            binding = "Control+Option+Command+H",
            id = "move.left",
        },
        {
            binding = "Control+Option+Command+J",
            id = "move.down",
        },
        {
            binding = "Control+Option+Command+K",
            id = "move.up",
        },
        {
            binding = "Control+Option+Command+L",
            id = "move.right",
        },
        {
            binding = "Unassigned",
            id = "moveWindowDown",
        },
        {
            binding = "Unassigned",
            id = "moveWindowUp",
        },
        {
            binding = "Unassigned",
            id = "moveWindowDownOrToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveWindowUpOrToWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "consumeWindowIntoColumn",
        },
        {
            binding = "Unassigned",
            id = "expelWindowFromColumn",
        },
        {
            binding = "Unassigned",
            id = "focusMonitorNext",
        },
        {
            binding = "Unassigned",
            id = "focusMonitorPrevious",
        },
        {
            binding = "Unassigned",
            id = "focusMonitorLast",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.left",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.right",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.up",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.down",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.left",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.right",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.up",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.down",
        },
        {
            binding = "Control+Option+Slash",
            id = "toggleFullscreen",
        },
        {
            binding = "Unassigned",
            id = "toggleNativeFullscreen",
        },
        {
            binding = "Control+Command+H",
            id = "moveColumn.left",
        },
        {
            binding = "Control+Command+L",
            id = "moveColumn.right",
        },
        {
            binding = "Control+Command+K",
            id = "moveColumn.up",
        },
        {
            binding = "Control+Command+J",
            id = "moveColumn.down",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToFirst",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToLast",
        },
        {
            binding = "Control+Option+T",
            id = "toggleColumnTabbed",
        },
        {
            binding = "Unassigned",
            id = "focusColumnFirst",
        },
        {
            binding = "Unassigned",
            id = "focusColumnLast",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.0",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.1",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.2",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.3",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.4",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.5",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.6",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.7",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.8",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.1",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.2",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.3",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.4",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.5",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.6",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.7",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.8",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.9",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.1",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.2",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.3",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.4",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.5",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.6",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.7",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.8",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.9",
        },
        {
            binding = "Unassigned",
            id = "cycleSizeForward",
        },
        {
            binding = "Unassigned",
            id = "cycleSizeBackward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowPrimarySpanForward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowPrimarySpanBackward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowSecondarySpanForward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowSecondarySpanBackward",
        },
        {
            binding = "Control+Option+Command+Slash",
            id = "toggleContainerFullPrimarySpan",
        },
        {
            binding = "Unassigned",
            id = "expandContainerToAvailablePrimarySpan",
        },
        {
            binding = "Control+Option+R",
            id = "resetWindowSecondarySpan",
        },
        {
            binding = "Unassigned",
            id = "resizeContainerPrimarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeContainerPrimarySpan.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowPrimarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowPrimarySpan.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowSecondarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowSecondarySpan.grow",
        },
        {
            binding = "Control+Option+B",
            id = "balanceSizes",
        },
        {
            binding = "Unassigned",
            id = "moveToRoot",
        },
        {
            binding = "Unassigned",
            id = "toggleSplit",
        },
        {
            binding = "Unassigned",
            id = "swapSplit",
        },
        {
            binding = "Control+Option+1",
            id = "setVisibleContainers.1",
        },
        {
            binding = "Control+Option+2",
            id = "setVisibleContainers.2",
        },
        {
            binding = "Control+Option+3",
            id = "setVisibleContainers.3",
        },
        {
            binding = "Control+Option+4",
            id = "setVisibleContainers.4",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.5",
        },
        {
            binding = "Control+Option+Right Bracket",
            id = "resizeGrow.horizontal",
        },
        {
            binding = "Control+Option+Quote",
            id = "resizeGrow.vertical",
        },
        {
            binding = "Control+Option+Left Bracket",
            id = "resizeShrink.horizontal",
        },
        {
            binding = "Control+Option+Semicolon",
            id = "resizeShrink.vertical",
        },
        {
            binding = "Unassigned",
            id = "resizeFocusedWindow.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeFocusedWindow.shrink",
        },
        {
            binding = "Unassigned",
            id = "preselect.left",
        },
        {
            binding = "Unassigned",
            id = "preselect.right",
        },
        {
            binding = "Unassigned",
            id = "preselect.up",
        },
        {
            binding = "Unassigned",
            id = "preselect.down",
        },
        {
            binding = "Unassigned",
            id = "preselectClear",
        },
        {
            binding = "Unassigned",
            id = "volumeUp",
        },
        {
            binding = "Unassigned",
            id = "volumeDown",
        },
        {
            binding = "Unassigned",
            id = "volumeMute",
        },
        {
            binding = "Unassigned",
            id = "mediaPlayPause",
        },
        {
            binding = "Unassigned",
            id = "mediaNext",
        },
        {
            binding = "Unassigned",
            id = "mediaPrevious",
        },
        {
            binding = "Unassigned",
            id = "toggleShortcutPause",
        },
        {
            binding = "Unassigned",
            id = "beginPrefix",
        },
        {
            binding = "Unassigned",
            id = "toggleWindowMode",
        },
        {
            binding = "Unassigned",
            id = "exitKeyboardMode",
        },
        {
            binding = "Unassigned",
            id = "openShellApp.example",
        },
        {
            binding = "Unassigned",
            id = "newShellAppWindow.example",
        },
        {
            binding = "Unassigned",
            id = "undo",
        },
        {
            binding = "Unassigned",
            id = "redo",
        },
        {
            binding = "Unassigned",
            id = "palette.mode.commands",
        },
        {
            binding = "Unassigned",
            id = "palette.nextResult",
        },
        {
            binding = "Unassigned",
            id = "palette.previousResult",
        },
        {
            binding = "Unassigned",
            id = "overview.nextDisplay",
        },
        {
            binding = "Unassigned",
            id = "overview.previousDisplay",
        },
        {
            binding = "Unassigned",
            id = "overview.nextSelection",
        },
        {
            binding = "Unassigned",
            id = "overview.previousSelection",
        },
        {
            binding = "Control+Option+P",
            id = "openCommandPalette",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.commands",
        },
        {
            binding = "Unassigned",
            id = "raiseAllFloatingWindows",
        },
        {
            binding = "Unassigned",
            id = "toggleFloatingFocus",
        },
        {
            binding = "Unassigned",
            id = "rescueOffscreenWindows",
        },
        {
            binding = "Control+Option+F",
            id = "toggleFocusedWindowFloating",
        },
        {
            binding = "Unassigned",
            id = "closeFocusedWindow",
        },
        {
            binding = "Control+Option+Comma",
            id = "openSettings",
        },
        {
            binding = "Unassigned",
            id = "setWindowMark",
        },
        {
            binding = "Unassigned",
            id = "removeWindowMark",
        },
        {
            binding = "Control+Option+W",
            id = "toggleWorkspaceBarVisibility",
        },
        {
            binding = "Unassigned",
            id = "toggleHiddenBarPanel",
        },
        {
            binding = "Hyper+G",
            id = "toggleQuakeTerminal",
        },
        {
            binding = "Unassigned",
            id = "toggleWorkspaceLayout",
        },
        {
            binding = "Control+Option+O",
            id = "toggleOverview",
        },
        {
            binding = "Unassigned",
            id = "toggleSystemStats",
        },
        {
            binding = "Control+Option+0",
            id = "cycleWorkspacePadding",
        },
        {
            binding = "Control+Option+D",
            id = "cycleFocusFeedback",
        },
        {
            binding = "Hyper+R",
            id = "sizeAndCenterFloatingWindow",
        },
        {
            binding = "Hyper+C",
            id = "centerFloatingWindow",
        },
        {
            binding = "Hyper+D",
            id = "centerFloatingWindowAtBottom",
        },
    },
    island = {
        enabled = false,
    },
    keyboardModes = {},
    monitorBarOverrides = {},
    monitorDwindleOverrides = {},
    monitorGapOverrides = {},
    monitorNiriOverrides = {},
    monitorOrientationOverrides = {},
    mouseWarp = {
        constrainToArrangement = false,
        enabled = false,
        margin = 1,
    },
    niri = {
        allowOverscroll = false,
        alwaysCenterSingleColumn = false,
        centerFocusedColumn = "never",
        containerPrimarySpanPresets = {
            0.25,
            0.3333333333333333,
            0.5,
            0.6666666666666666,
            0.75,
        },
        edgeGaps = false,
        edgePeekPercent = 0,
        fitToVisibleContainerCount = true,
        infiniteLoop = false,
        keepExistingWindowWidth = false,
        keepSizeOnUnstack = false,
        keepSizesOnDisplayMove = false,
        keepSizesOnSettingsChange = false,
        keepStripEndsOnScreen = false,
        moveWindowStacksIntoColumn = true,
        overscrollVisibleStripPercent = 5,
        resizeStepPercent = 5,
        shrinkToFit = true,
        singleWindowFit = "fill",
        visibleContainerCount = 2,
        defaultContainerPrimarySpan = "auto",
        tabWhenVCFull = false,
    },
    overview = {
        backdrop = {
            alpha = 0,
            blue = 0.08,
            green = 0.05,
            red = 0.05,
        },
        enabled = true,
        invertScrollDirection = false,
        matchFocusBorder = true,
        mouseScrollSpeed = 1,
        windowBorders = {
            hovered = {
                alpha = 1,
                blue = 1,
                green = 0.6,
                red = 0.4,
            },
            normal = {
                alpha = 0.5,
                blue = 0.35,
                green = 0.3,
                red = 0.3,
            },
            selected = {
                alpha = 1,
                blue = 0.4,
                green = 0.8,
                red = 0.3,
            },
        },
        zoom = 1,
    },
    quakeTerminal = {
        animationDuration = 0.2,
        autoHide = false,
        backgroundBlurRadius = 0,
        backgroundEffect = "standardBlur",
        enabled = true,
        heightPercent = 60,
        monitorMode = "focusedWindow",
        opacity = 0.9,
        position = "bottom",
        widthPercent = 60,
    },
    routing = {
        arrangements = {},
        mode = "macOS",
    },
    scratchpads = {
        autoHide = false,
        labels = {},
        autoMove = true,
        autoMoveSlots = {
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 2,
                vertical = "keep",
            },
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 3,
                vertical = "keep",
            },
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 4,
                vertical = "keep",
            },
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 5,
                vertical = "keep",
            },
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 6,
                vertical = "keep",
            },
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 7,
                vertical = "keep",
            },
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 8,
                vertical = "keep",
            },
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 9,
                vertical = "keep",
            },
            {
                autoFit = false,
                horizontal = "keep",
                outerGaps = false,
                slot = 10,
                vertical = "keep",
            },
        },
    },
    shellPermissions = {
        programs = {},
        services = {
            lyrics = false,
            weather = false,
        },
        widgets = {},
    },
    statusBar = {
        showAppNames = false,
        showIcon = true,
        showLayout = true,
        showWorkspaceName = false,
        useWorkspaceId = false,
        enabled = false,
    },
    statusMenu = {
        hiddenControls = {
            "focusCrossesMonitorAtEdge",
            "focusFollowsMouse",
            "focusFollowsWindowToMonitor",
            "hiddenBarEnabled",
            "mouseWarpEnabled",
            "moveCrossesMonitorAtEdge",
            "moveMouseToFocusedWindow",
        },
        hiddenMenuItems = {},
        showControlHelp = true,
        showControls = true,
        showMenuItems = true,
    },
    workspaceBar = {
        autoHide = false,
        autoHideHideDelayMilliseconds = 0,
        autoHideRevealDelayMilliseconds = 0,
        backgroundOpacity = 0.1,
        deduplicateAppIcons = false,
        enabled = true,
        excludedBundleIDs = {},
        fullWidth = false,
        fullWidthNotchMode = "rightOfNotch",
        height = 24,
        hideEmptyWorkspaces = false,
        hideInNativeFullscreen = false,
        hoverPreviewsEnabled = true,
        iconOverrides = {},
        notchActiveZoneWidth = 180,
        notchMode = "moveBelowMenuBar",
        notificationBadgeRefreshIntervalSeconds = 5,
        notificationBadges = "off",
        position = "overlappingMenuBar",
        reserveLayoutSpace = false,
        revealHoldMilliseconds = 200,
        revealModifier = "off",
        showAccentHighlights = true,
        showFloatingWindows = false,
        showItemBackgrounds = true,
        showLabels = true,
        solidBlackBackground = false,
        systemStatsButton = false,
        transparentBackground = false,
        windowLevel = "popup",
        xOffset = 0,
        yOffset = 0,
    },
    workspacePaddingPresets = {
        {
            name = "Single",
            displays = {},
        },
        {
            name = "Wide 1",
            displays = {},
        },
        {
            name = "Wide 2",
            displays = {},
        },
    },
    workspaces = {
        {
            id = "AD36F001-C57E-41A5-AC1D-DF5249D007F0",
            layoutType = "niri",
            monitorAssignment = {
                type = "main",
            },
            name = "1",
            visibleContainers = {},
            padding = "Single",
        },
        {
            id = "454CECD4-5E9D-4ED1-95D7-979D48817F5F",
            layoutType = "dwindle",
            monitorAssignment = {
                type = "main",
            },
            name = "2",
        },
        {
            id = "BEB842B5-E894-4791-9FD1-397C3CDD3538",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "3",
        },
        {
            id = "248AA883-2261-4D45-943C-79C0E46A232B",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "4",
        },
        {
            id = "4081E96B-89DD-4225-9E95-6AE30585AACF",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "5",
            visibleContainers = {},
            padding = "Wide 1",
        },
        {
            id = "7093C3CB-9513-4AED-91F9-59F783800BB7",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "6",
        },
    },
    centerFloatingWindow = {
        newWindows = true,
    },
}
return settings
