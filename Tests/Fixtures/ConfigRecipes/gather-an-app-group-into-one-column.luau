local wm = omniwm
local group: { [string]: boolean } = { ["com.apple.Safari"] = true, ["com.mitchellh.ghostty"] = true }
local limit = 64
wm.keymap.set("Control+Option+Shift+G", function(ctx: ConfigContext)
    local rows = ctx.windows
    if not rows or (ctx.truncated and ctx.truncated.windows) then return end
    local ids: { string } = {}
    for _, row in rows do
        if row.bundleId and group[row.bundleId] and not row.floating and not row.minimized and not row.fullscreen then
            table.insert(ids, row.id)
        end
    end
    if #ids > limit then
        wm.notify("Too many windows to gather at once")
    elseif #ids > 0 then
        wm.dispatch("window", "gather", ids, "all")
    end
end, { reads = { "windows" } })
