local wm = omniwm
wm.command("Focus Recent Safari Window", function(ctx: ConfigContext)
    local rows, truncated = ctx.windows, ctx.truncated
    local details = truncated and truncated.details
    if not rows or (truncated and truncated.windows) or (details and details.windows) then
        return
    end
    local bestId: string? = nil
    local bestRank = math.huge
    for _, row in rows do
        local rank = row.focusRank
        if row.bundleId == "com.apple.Safari" and rank and rank < bestRank then
            bestId, bestRank = row.id, rank
        end
    end
    if bestId then
        wm.dispatch("window", "focus", bestId)
    end
end, { reads = { "windows", "details" } })
