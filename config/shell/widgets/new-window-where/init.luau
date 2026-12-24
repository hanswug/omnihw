local OPTIONS = table.freeze({
    { id = "first", symbol = "arrow.left.to.line", text = "First" },
    { id = "last", symbol = "arrow.right.to.line", text = "Last" },
    { id = "left", symbol = "arrow.left", text = "Left" },
    { id = "right", symbol = "arrow.right", text = "Right" },
    { id = "focused", symbol = "scope", text = "On Focused" },
})

local function rule(ctx)
    local bar = ctx.data.bar
    return bar and bar.newWindows, bar
end

local function current(rules)
    for _, option in OPTIONS do
        if option.id == rules.where then
            return option
        end
    end
    return OPTIONS[1]
end

function render(ctx)
    local rules, bar = rule(ctx)
    if rules == nil then
        return ui.box{ w = 0, h = 0 }
    end
    local option = current(rules)
    return ui.row{
        h = if bar.style then bar.style.height - 4 else nil,
        pad = 8,
        gap = 4,
        radius = 6,
        hover = "foreground/0.08",
        hoverAnimate = 0.12,
        onClick = "cycle-new-window-where",
        onRightClick = ui.popout,
        help = `New windows, where: {option.text}. Click for the next, right-click to pick.`,
        ui.symbol{ name = option.symbol, w = 13, h = 13 },
        ui.text{ text = option.text },
    }
end

function popout(ctx)
    local rules = rule(ctx)
    if rules == nil then
        return ui.column{}
    end
    local rows = { gap = 2, center = false }
    for _, option in OPTIONS do
        local selected = option.id == rules.where
        local disabled = option.id == "new-column" and rules.joinWhenFull
        rows[#rows + 1] = ui.row{
            w = 200,
            pad = 6,
            gap = 8,
            radius = 7,
            opacity = if disabled then 0.35 else 1,
            hover = if disabled then nil else "foreground/0.08",
            onClick = if disabled then nil else "set-new-window-where " .. option.id,
            help = if disabled then "Not available while Join When VC Full is on" else nil,
            ui.symbol{ name = option.symbol, w = 16, h = 14, color = if selected then "accent" else "secondaryForeground" },
            ui.text{ text = option.text, size = 13, grow = 1 },
            ui.symbol{ name = "checkmark", w = 12, h = 12, color = "accent", opacity = if selected then 1 else 0 },
        }
    end
    return ui.column{
        pad = 12,
        gap = 8,
        radius = 20,
        material = "glass",
        center = false,
        ui.text{ text = "New windows, where", size = 13, weight = "semibold" },
        ui.column(rows),
    }
end
