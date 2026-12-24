local picker = require("../lib/bar-picker")

local TITLE = "Padding"
local SYMBOL = "square.arrowtriangle.4.outward"

function render(ctx)
    local bar = ctx.data.bar
    if bar == nil then
        return picker.empty()
    end
    local name = bar.padding or "Off"
    return picker.button(ctx, { symbol = SYMBOL, text = name, onClick = "cycle-workspace-padding", help = `{TITLE}: {name}` })
end

function popout(ctx)
    local bar = ctx.data.bar
    local current = bar and bar.padding
    local entries = { { symbol = "rectangle", text = "Off", selected = current == nil, command = "set-workspace-padding 0" } }
    for position, name in (bar and bar.paddings) or {} do
        entries[#entries + 1] = { symbol = SYMBOL, text = name, selected = name == current,
            command = `set-workspace-padding {position}` }
    end
    return picker.list(TITLE, entries)
end
