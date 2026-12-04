omniwm.command("Check Saved Window Rules", function(ctx)
    local rules = ctx.rules or {}
    for _, rule in rules do
        if not rule.isValid then
            local problem = rule.validationMessages[1] or "The saved rule is invalid."
            omniwm.notify(string.format("Window rule %d: %s", rule.position, problem))
            return
        end
    end
    if ctx.truncated and ctx.truncated.rules then
        omniwm.notify("The rule list is incomplete.")
    else
        omniwm.notify(string.format("Checked %d saved window rules. No problems found.", #rules))
    end
end, { reads = { "rules" } })
