omniwm.command("Show TextEdit Window Size", function(ctx)
    for _, app in ctx.apps or {} do
        if app.bundleId == "com.apple.TextEdit" then
            local width, height = app.windowWidth, app.windowHeight
            if width and height then
                omniwm.notify(string.format("TextEdit: %.0f × %.0f points", width, height))
            else
                omniwm.notify("TextEdit's window size is unknown.")
            end
            return
        end
    end
    if ctx.truncated and ctx.truncated.apps then
        omniwm.notify("The app list is incomplete.")
    else
        omniwm.notify("No managed TextEdit window was found.")
    end
end, { reads = { "apps" } })
