local wm = omniwm
local function cycle(chord: string, step: number)
    wm.keymap.set(chord, function(ctx: ConfigContext)
        local monitors, placement, id = ctx.monitors, ctx.placement, ctx.windowId
        if not monitors or not placement or not id then return end
        for index, monitor in monitors do
            if monitor.id == placement.display then
                local target = monitors[(index - 1 + step) % #monitors + 1]
                wm.dispatch("window", "move-to-workspace", id, { display = target.id })
                return
            end
        end
    end, { reads = { "placement", "monitors" } })
end
cycle("Control+Option+Shift+N", 1)
cycle("Control+Option+Shift+P", -1)
