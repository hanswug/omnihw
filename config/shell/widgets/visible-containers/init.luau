function render(ctx)
    local count = ctx.data.visibleContainers
    if count == nil then
        return ui.box{ w = 0, h = 0 }
    end
    local label = ui.text{ text = if count == 0 then "VC Off" else `VC {count}` }
    local bar = ctx.data.bar
    if bar ~= nil and bar.tabWhenVCFull then
        return ui.row{ pad = 8, gap = 4, label, ui.symbol{ name = "rectangle.stack", w = 13, h = 13 } }
    end
    return ui.row{ pad = 8, label }
end
