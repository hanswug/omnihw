local wm = omniwm
local destinations: { [string]: string } = {
    ["com.apple.Safari"] = "2",
    ["com.apple.mail"] = "3",
}
wm.keymap.set("Control+Option+Shift+B", function(ctx: ConfigContext)
    local windows, workspaces = ctx.windows, ctx.workspaces
    if not windows or not workspaces then return end
    if ctx.truncated and (ctx.truncated.windows or ctx.truncated.workspaces) then return end

    local ids: { [string]: string } = {}
    for _, workspace in workspaces do
        ids[workspace.name] = workspace.id
    end

    local rows: { ConfigBatchRow } = {}
    for _, window in windows do
        local destination = window.bundleId and destinations[window.bundleId]
        if destination and window.id ~= ctx.windowId and not window.floating
            and not window.minimized and not window.fullscreen and window.workspace ~= destination then
            local workspaceId, fromWorkspaceId = ids[destination], ids[window.workspace]
            if not workspaceId or not fromWorkspaceId then return end
            local row: ConfigBatchRow = {
                action = "move-to-workspace", id = window.id,
                workspaceId = workspaceId, fromWorkspaceId = fromWorkspaceId,
            }
            table.insert(rows, row)
        end
    end
    if #rows > 64 then
        wm.notify("Too many windows to route at once")
    elseif #rows > 0 then
        wm.dispatch("batch", rows)
    end
end, { reads = { "windows", "workspaces" } })
