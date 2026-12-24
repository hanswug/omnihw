local MAX_COUNT = 4

function render(ctx)
    local count = ctx.data.visibleContainers
    if count == nil then
        return ui.box{ w = 0, h = 0 }
    end
    local bar = ctx.data.bar
    local label = ui.text{ text = if count == 0 then "VC Off" else `VC {count}` }
    local mark = if bar ~= nil and bar.newWindows ~= nil and bar.newWindows.joinWhenFull
        then ui.symbol{ name = "rectangle.stack", w = 13, h = 13 }
        else nil
    if bar ~= nil and bar.layout == "dwindle" then
        return ui.row{ pad = 8, gap = 4, label, mark }
    end
    local nextCount = if count >= MAX_COUNT then 1 else count + 1
    return ui.row{
        h = if bar ~= nil and bar.style then bar.style.height - 4 else nil,
        pad = 8,
        gap = 4,
        radius = 6,
        hover = "foreground/0.08",
        hoverAnimate = 0.12,
        onClick = `set-visible-containers {nextCount}`,
        help = `Visible Containers: {count}. Click for {nextCount}.`,
        label,
        mark,
    }
end
