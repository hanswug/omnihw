local picker = require("../lib/bar-picker")

local TITLE = "New windows, where"
local OPTIONS = table.freeze({
    { id = "first", symbol = "arrow.left.to.line", text = "First" },
    { id = "last", symbol = "arrow.right.to.line", text = "Last" },
    { id = "left", symbol = "arrow.left", text = "Left" },
    { id = "right", symbol = "arrow.right", text = "Right" },
    { id = "focused", symbol = "scope", text = "On Focused" },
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
        if option.id == current.where then
            return picker.button(ctx, { symbol = option.symbol, onClick = "cycle-new-window-where", help = `{TITLE}: {option.text}` })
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
        entries[#entries + 1] = { symbol = option.symbol, text = option.text, selected = option.id == current.where,
            command = "set-new-window-where " .. option.id, disabled = disabled,
            help = if disabled then "Not available while Join When VC Full is on" else nil }
    end
    return picker.list(TITLE, entries)
end
