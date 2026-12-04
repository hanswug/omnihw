omniwm.command("Re-apply Rules to Focused App", function(ctx)
    for _, window in ctx.workspaceWindows or {} do
        if window.id == ctx.windowId and window.pid then
            omniwm.dispatch("rule", "apply", { pid = window.pid })
            return
        end
    end
end, { reads = { "workspaceWindows", "details" } })
