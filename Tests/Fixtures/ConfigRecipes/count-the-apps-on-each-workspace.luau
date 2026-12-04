omniwm.command("Show Workspace Apps", function(ctx: ConfigContext)
    local bar = ctx.workspaceBar
    if not bar then
        return
    end
    for _, display in bar.displays do
        if display.id == bar.interactionDisplay then
            local parts = {}
            for _, workspace in display.workspaces do
                table.insert(parts, workspace.displayName .. ": " .. #workspace.windows)
            end
            omniwm.notify(table.concat(parts, ", "))
            return
        end
    end
end, { reads = { "workspaceBar" } })
