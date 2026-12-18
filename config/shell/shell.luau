return {
    profiles = {
        default = {
            theme = "hans",
            workspaceBar = {
                barFill = "background",
                transparentBackground = false,
                showItemBackgrounds = false,
                showAccentHighlights = true,
                position = "overlappingMenuBar",
                fullWidthNotchMode = "moveBelowMenuBar",
                reserveLayoutSpace = false,
                autoHide = false,
                fullWidth = false,
                notificationBadges = "off",
                showFloatingWindows = true,
                windowLevel = "popup",
                hoverPreviewsEnabled = false,
                notchMode = "moveBelowMenuBar",
                height = 32,
                backgroundOpacity = 1,
                textColor = {
                    alpha = 1,
                    blue = 1,
                    green = 1,
                    red = 1,
                },
                revealModifier = "control",
                solidBlackBackground = false,
            },
            widgets = {
                workspaces = {
                    compact = false,
                    indicator = "underline",
                    occupiedBackground = false,
                    showColumnGroups = false,
                },
            },
            center = {},
            leading = {
                "apple-menu",
                "app-menu",
                "omniwm",
                "workspaces",
                "scratchpads",
            },
            trailing = {
                "padding",
                "visible-containers",
            },
        },
    },
}
