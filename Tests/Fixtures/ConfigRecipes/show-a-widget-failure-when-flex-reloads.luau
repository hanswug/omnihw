omniwm.on("config.reloaded", function(ctx: ConfigReloadEvent)
    local shell = ctx.shell
    if not shell then return end
    for _, widget in shell.widgets do
        if widget.state == "failed" or widget.state == "fallback" then
            omniwm.notify(widget.name .. ": " .. (widget.error or widget.state))
            return
        end
    end
end, { reads = { "shell" } })
