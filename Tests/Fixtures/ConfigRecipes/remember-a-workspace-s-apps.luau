local wm = omniwm
local key = "work.apps"

wm.command("Remember Work Apps", function(ctx: ConfigContext)
    local windows = ctx.workspaceWindows
    if not windows or (ctx.truncated and ctx.truncated.workspaceWindows) then
        return
    end
    local apps: { ConfigStoreValue } = {}
    local seen: { [string]: boolean } = {}
    for _, window in windows do
        local app = window.bundleId
        if app and not seen[app] then
            seen[app] = true
            table.insert(apps, app)
        end
    end
    wm.store.set(key, apps)
    wm.notify("Remembered " .. #apps .. " apps")
end, { reads = { "workspaceWindows" } })

wm.command("Open Work Apps", function()
    local apps = wm.store.get(key)
    if type(apps) == "table" then
        for _, app in apps do
            if type(app) == "string" then
                wm.openApp(app)
            end
        end
    end
end)

wm.command("Forget Work Apps", function()
    wm.store.clear(key)
end)
