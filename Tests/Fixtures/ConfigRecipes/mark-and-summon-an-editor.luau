local wm = omniwm
local name = "editor"
wm.keymap.set("Control+Option+Shift+E", function()
    wm.dispatch("mark", "set", name)
end)
wm.keymap.set("Control+Option+Shift+S", function()
    wm.dispatch("mark", "summon", name)
end)
wm.command("Show Editor Mark", function(ctx: ConfigContext)
    for _, mark in ctx.marks or {} do
        if mark.name == name then
            wm.notify(name .. " is on workspace " .. mark.workspace)
            return
        end
    end
    if ctx.truncated and ctx.truncated.marks then
        wm.notify("The mark list was cut short.")
    else
        wm.notify("No window is marked " .. name .. ".")
    end
end, { reads = { "marks" } })
