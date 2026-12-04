local wm = omniwm
wm.keymap.set("Control+Option+J", function(ctx: ConfigContext)
    local windows, current = ctx.workspaceWindows, ctx.windowId
    if not windows or (ctx.truncated and ctx.truncated.workspaceWindows) then return end
    local ring: { string } = {}
    for _, floating in { true, false } do
        for _, window in windows do
            if window.floating == floating and not window.minimized then table.insert(ring, window.id) end
        end
    end
    if #ring == 0 then return end
    local nextId = ring[1]
    for index, id in ring do
        if id == current then nextId = ring[index % #ring + 1] end
    end
    wm.dispatch("window", "focus", nextId)
end, { reads = { "workspaceWindows" } })
