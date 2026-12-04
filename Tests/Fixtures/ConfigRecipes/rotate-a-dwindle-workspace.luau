local wm = omniwm
wm.keymap.set("Control+Option+Shift+R", function(ctx: ConfigContext)
    local tree = ctx.dwindle
    if not tree then return end
    local nodes: { ConfigDwindleNode } = {}
    for index, node in tree.nodes do
        if node.kind == "split" then
            local turned = if node.orientation == "horizontal" then "vertical" else "horizontal"
            nodes[index] = { kind = "split", orientation = turned, ratio = node.ratio }
        else
            nodes[index] = node
        end
    end
    wm.dispatch("dwindle", "replace", {
        workspaceId = tree.workspaceId, revision = tree.revision, preselect = tree.preselect, nodes = nodes,
    })
end, { reads = { "dwindle" } })
