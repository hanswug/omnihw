local picker = require("../lib/bar-picker")

local TITLE = "New windows, how"
local OPTIONS = table.freeze({
    { id = "new-column", symbol = "rectangle.split.2x1", text = "New Column" },
    { id = "tabbed", symbol = "rectangle.topthird.inset.filled", text = "Tabbed" },
    { id = "stacked", symbol = "rectangle.split.1x2", text = "Stacked" },
})

local function rules(ctx)
    local bar = ctx.data.bar
    return bar and bar.newWindows
end

function render(ctx)
    local current = rules(ctx)
    if current == nil then
        return picker.empty()
    end
    for _, option in OPTIONS do
        if option.id == current.how then
            return picker.button(ctx, { symbol = option.symbol, onClick = "cycle-new-window-how", help = `{TITLE}: {option.text}` })
        end
    end
    return picker.empty()
end

function popout(ctx)
    local current = rules(ctx)
    if current == nil then
        return ui.column{}
    end
    local entries = {}
    for _, option in OPTIONS do
        local disabled = option.id == "new-column" and current.joinWhenFull
        entries[#entries + 1] = { symbol = option.symbol, text = option.text, selected = option.id == current.how,
            command = "set-new-window-how " .. option.id, disabled = disabled,
            help = if disabled then "Not available while Join When VC Full is on" else nil }
    end
    return picker.list(TITLE, entries)
end
