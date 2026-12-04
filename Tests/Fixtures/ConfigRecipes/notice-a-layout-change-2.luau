omniwm.on("layout.changed", function(e: ConfigLookups)
    for _, workspace in e.workspaces or {} do
        local columns = workspace.columns
        if workspace.current and columns then
            for position, column in columns do
                omniwm.log(position, column.mode, column.viewport)
            end
        end
    end
end, { reads = { "workspaces", "details" } })
