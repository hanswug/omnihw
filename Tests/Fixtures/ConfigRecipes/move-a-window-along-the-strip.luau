local wm = omniwm
local function alongStrip(forward: boolean): ConfigFunction
    return function(ctx)
        local p, id = ctx.placement, ctx.windowId
        if not id or not p or not p.column or not p.display then return end
        local direction: "left" | "right" | "up" | "down" =
            if p.vertical then (if forward then "up" else "down") else (if forward then "right" else "left")
        if #p.members > 1 then
            wm.dispatch("window", "place-in-own-column", id, if forward then p.column + 1 else p.column)
        elseif p.column == (if forward then p.columns else 1) then
            local fallback: "left" | "right" | "up" | "down" =
                if p.vertical then (if forward then "right" else "left") else (if forward then "down" else "up")
            wm.dispatch("window", "move-to-workspace", id, {
                neighbor = direction,
                fallbackNeighbor = fallback,
                of = p.display,
                fromEdge = true,
                column = if forward then 1 else nil,
            })
        else
            wm.dispatch("window", "move-column", id, direction)
        end
    end
end
wm.keymap.set("Control+Option+Shift+]", alongStrip(true), { reads = { "placement" } })
wm.keymap.set("Control+Option+Shift+[", alongStrip(false), { reads = { "placement" } })
