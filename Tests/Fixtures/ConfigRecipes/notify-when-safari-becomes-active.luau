omniwm.on("app.activated", function(e: ConfigAppEvent)
    omniwm.notify(e.name or "Safari")
end, { filter = { bundleId = "com.apple.Safari" } })
