local wm = omniwm
local limit = 64
local function equalize(chord: string, span: string)
    wm.keymap.set(chord, function(ctx: ConfigContext)
        local rows = ctx.workspaceWindows
        if not rows or (ctx.truncated and ctx.truncated.workspaceWindows) then return end
        local first: { [number]: string } = {}
        local count = 0
        for _, row in rows do
            local column = row.column
            if column and not first[column] then
                first[column] = row.id
                count += 1
            end
        end
        if count > limit then
            wm.notify("Too many columns to resize at once")
            return
        end
        for _, id in first do
            wm.dispatch("window", "set-container-primary-span", id, span)
        end
    end, { reads = { "workspaceWindows", "columns" } })
end
equalize("Control+Option+Shift+2", "50%")
equalize("Control+Option+Shift+3", "33.333%")
