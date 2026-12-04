local wm = omniwm
local returnTile: string? = nil
wm.keymap.set("Control+Option+G", function(ctx: ConfigContext)
    local windows, current = ctx.workspaceWindows, ctx.windowId
    if not windows or (ctx.truncated and ctx.truncated.workspaceWindows) then return end
    local floating: { string } = {}
    local tiled: { [string]: boolean } = {}
    local position: number? = nil
    for _, window in windows do
        if window.minimized then continue end
        if window.floating then
            table.insert(floating, window.id)
            if window.id == current then position = #floating end
        else
            tiled[window.id] = true
        end
    end
    if #floating == 0 then return end
    if position == nil then
        returnTile = if current and tiled[current] then current else nil
        wm.dispatch("window", "focus", floating[1])
    elseif position < #floating then
        wm.dispatch("window", "focus", floating[position + 1])
    elseif returnTile and tiled[returnTile] then
        wm.dispatch("window", "focus", returnTile)
    else
        wm.dispatch("window", "focus", floating[1])
    end
end, { reads = { "workspaceWindows" } })
