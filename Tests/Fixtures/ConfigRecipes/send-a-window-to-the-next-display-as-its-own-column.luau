local wm = omniwm
local function send(chord: string, direction: "left" | "right")
    wm.keymap.set(chord, function(ctx: ConfigContext)
        if ctx.windowId then
            wm.dispatch("window", "move-to-workspace", ctx.windowId, { neighbor = direction })
        end
    end)
end
send("Control+Option+Shift+H", "left")
send("Control+Option+Shift+L", "right")
