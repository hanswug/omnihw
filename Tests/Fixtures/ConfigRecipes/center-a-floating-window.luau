local wm = omniwm
wm.keymap.set("Control+Option+C", function(ctx: ConfigContext)
    local windows, monitors = ctx.workspaceWindows, ctx.monitors
    if not windows or not monitors then return end
    for _, window in windows do
        local frame = window.frame
        if window.id == ctx.windowId and window.floating and frame then
            for _, monitor in monitors do
                local area = monitor.workingFrame
                if monitor.id == window.monitor and area then
                    wm.dispatch("window", "set-floating-frame", window.id, {
                        x = area.x + (area.width - frame.width) / 2,
                        y = area.y + (area.height - frame.height) / 2,
                    })
                end
            end
        end
    end
end, { reads = { "workspaceWindows", "monitors", "frames" } })
