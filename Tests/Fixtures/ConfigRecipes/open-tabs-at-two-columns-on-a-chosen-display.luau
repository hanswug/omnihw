omniwm.placement {
    match = { display = "Built-in Display" },
    niri = {
        otherwise = { kind = "own-column", tabbed = true },
        atColumnCount = { count = 2, action = { kind = "focused-tab" } },
    },
}
