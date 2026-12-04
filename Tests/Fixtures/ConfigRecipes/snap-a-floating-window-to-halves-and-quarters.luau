local wm = omniwm
local function place(chord: string, left: number, top: number, width: number, height: number)
    wm.keymap.set(chord, function(ctx: ConfigContext)
        local placement, monitors, id = ctx.placement, ctx.monitors, ctx.windowId
        if not placement or not monitors or not id then return end
        for _, monitor in monitors do
            local area = monitor.workingFrame
            if monitor.id == placement.display and area then
                wm.dispatch("window", "set-floating-frame", id, {
                    x = area.x + left * area.width,
                    y = area.y + (1 - top - height) * area.height,
                    width = width * area.width,
                    height = height * area.height,
                })
            end
        end
    end, { reads = { "placement", "monitors", "frames" } })
end
place("Control+Option+Left Arrow", 0, 0, 0.5, 1)
place("Control+Option+Right Arrow", 0.5, 0, 0.5, 1)
place("Control+Option+Q", 0, 0, 0.5, 0.5)
place("Control+Option+W", 0.5, 0, 0.5, 0.5)
place("Control+Option+A", 0, 0.5, 0.5, 0.5)
place("Control+Option+S", 0.5, 0.5, 0.5, 0.5)
