omniwm.command("Move Work Right", function(ctx: ConfigContext)
    for _, workspace in ctx.workspaces or {} do
        if workspace.displayName == "Work" then
            local target = { id = workspace.id }
            omniwm.dispatch("workspace", "move-to-monitor", target, "right", { force = true })
            omniwm.dispatch("workspace", "rename", target, "Work, moved")
            return
        end
    end
    omniwm.notify("No workspace is named Work.")
end, { reads = { "workspaces", "details" } })
