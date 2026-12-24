local picker = require("../lib/bar-picker")

local TITLE = "Visible Containers"
local MAX_COUNT = 4

function render(ctx)
    local count = ctx.data.visibleContainers
    local bar = ctx.data.bar
    if count == nil or bar == nil then
        return picker.empty()
    end
    if bar.layout == "dwindle" then
        return ui.row{ pad = 8, ui.text{ text = `VC {count}` } }
    end
    return picker.button(ctx, {
        text = `VC {count}`,
        mark = if bar.newWindows ~= nil and bar.newWindows.joinWhenFull then "rectangle.stack" else nil,
        onClick = `set-visible-containers {if count >= MAX_COUNT then 1 else count + 1}`,
        help = `{TITLE}: {count}`,
    })
end

function popout(ctx)
    local count = ctx.data.visibleContainers
    local entries = {}
    for number = 1, MAX_COUNT do
        entries[number] = { symbol = `{number}.square`, text = if number == 1 then "1 column" else `{number} columns`,
            selected = number == count, command = `set-visible-containers {number}` }
    end
    return picker.list(TITLE, entries)
end
