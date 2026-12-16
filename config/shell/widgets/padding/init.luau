local SYMBOL = "square.arrowtriangle.4.outward"

function render(ctx)
    local bar = ctx.data.bar
    if bar == nil then
        return ui.box{ w = 0, h = 0 }
    end
    local name = bar.padding or "Off"
    return ui.row{
        pad = 8,
        gap = 4,
        onClick = "cycle-workspace-padding",
        help = `Padding: {name}. Click to cycle the presets on this display.`,
        ui.symbol{ name = SYMBOL, w = 13, h = 13 },
        ui.text{ text = name },
    }
end
