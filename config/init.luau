-- Personal quirks and automation on top of OmniHW (Hans).
-- The #1400 scratchpad toggleOrFocus script was retired 2026-12-12: the native toggle brings a covered slot forward (upstream 0583aac2a).

-- One set of sizing keys for both layouts (2026-12-15): Niri cycles the width or height presets,
-- Dwindle grows or shrinks the focused window.
local wm = omniwm

local function sizing(chord: string, niri: ConfigAction, dwindle: ConfigAction)
    wm.keymap.set(chord, function(ctx: ConfigContext)
        local layout = ctx.layout
        for _, row in ctx.workspaces or {} do
            if row.focused or row.name == ctx.workspace then
                layout = row.layout or layout
                break
            end
        end
        wm.dispatch(if layout == "dwindle" then dwindle else niri)
    end, { reads = { "workspaces" } })
end

sizing("Control+Option+Equal", wm.cmd.cycleWindowPrimarySpan("forward"), wm.cmd.resize("horizontal", "grow"))
sizing("Control+Option+Minus", wm.cmd.cycleWindowPrimarySpan("backward"), wm.cmd.resize("horizontal", "shrink"))
sizing("Control+Option+Command+Equal", wm.cmd.cycleWindowSecondarySpan("forward"), wm.cmd.resize("vertical", "grow"))
sizing("Control+Option+Command+Minus", wm.cmd.cycleWindowSecondarySpan("backward"), wm.cmd.resize("vertical", "shrink"))
