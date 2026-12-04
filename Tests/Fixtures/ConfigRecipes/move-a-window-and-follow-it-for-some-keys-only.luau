local wm = omniwm
local function moveAndFollow(chord: string, workspace: number)
    wm.keymap.set(chord, function(ctx: ConfigContext)
        local id = ctx.windowId
        if not id then return end
        wm.dispatch("window", "move-to-workspace", id, workspace)
        wm.dispatch("window", "focus", id)
    end)
end
moveAndFollow("Control+Option+Shift+1", 1)
moveAndFollow("Control+Option+Shift+2", 2)
