omniwm.on("window.moved", function(e: ConfigWindowGeometry)
    for _, window in e.windows or {} do
        if window.id == e.id and window.floating then
            omniwm.notify(string.format("Window moved to (%.0f, %.0f)", e.frame.x, e.frame.y))
            return
        end
    end
end, { reads = { "windows" } })
