local SYMBOL = "square.arrowtriangle.4.outward"

function render(ctx)
    local bar = ctx.data.bar
    if bar == nil then
        return ui.box{ w = 0, h = 0 }
    end
    local name = bar.padding or "Off"
    return ui.row{
        h = if bar.style then bar.style.height - 4 else nil,
        pad = 8,
        gap = 4,
        radius = 6,
        hover = "foreground/0.08",
        hoverAnimate = 0.12,
        onClick = "cycle-workspace-padding",
        help = `Padding: {name}. Click to cycle the presets on this display.`,
        ui.symbol{ name = SYMBOL, w = 13, h = 13 },
        ui.text{ text = name },
    }
end
