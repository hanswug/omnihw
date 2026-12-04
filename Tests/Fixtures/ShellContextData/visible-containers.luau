function render(ctx)
    local count = ctx.data.visibleContainers
    if count == nil then
        return ui.box{ w = 0, h = 0 }
    end
    return ui.row{ pad = 8, ui.text{ text = if count == 0 then "VC Off" else `VC {count}` } }
end
