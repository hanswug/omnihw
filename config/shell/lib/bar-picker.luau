-- One look for the bar widgets that cycle on click and offer a list on right-click.
local picker = {}

function picker.empty()
    return ui.box{ w = 0, h = 0 }
end

function picker.button(ctx, props)
    local style = ctx.data.bar.style
    local size = if props.text then 13 else 15
    return ui.row{
        h = if style then style.height - 4 else nil,
        pad = 8,
        gap = 4,
        radius = 6,
        hover = "foreground/0.08",
        hoverAnimate = 0.12,
        onClick = props.onClick,
        onRightClick = ui.popout,
        help = `{props.help}. Click for the next, right-click to pick.`,
        if props.symbol then ui.symbol{ name = props.symbol, w = size, h = size } else nil,
        if props.text then ui.text{ text = props.text } else nil,
        if props.mark then ui.symbol{ name = props.mark, w = 13, h = 13 } else nil,
    }
end

function picker.list(title, entries)
    local rows = { gap = 2, center = false }
    for _, entry in entries do
        rows[#rows + 1] = ui.row{
            w = 200,
            pad = 6,
            gap = 8,
            radius = 7,
            opacity = if entry.disabled then 0.35 else 1,
            hover = if entry.disabled then nil else "foreground/0.08",
            onClick = if entry.disabled then nil else entry.command,
            help = entry.help,
            ui.symbol{ name = entry.symbol, w = 16, h = 14, color = if entry.selected then "accent" else "secondaryForeground" },
            ui.text{ text = entry.text, size = 13, grow = 1 },
            ui.symbol{ name = "checkmark", w = 12, h = 12, color = "accent", opacity = if entry.selected then 1 else 0 },
        }
    end
    return ui.column{
        pad = 12,
        gap = 8,
        radius = 20,
        material = "glass",
        center = false,
        ui.text{ text = title, size = 13, weight = "semibold" },
        ui.column(rows),
    }
end

return table.freeze(picker)
