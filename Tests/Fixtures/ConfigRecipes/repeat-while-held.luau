local wm = omniwm
local resize = wm.keymap.mode("resize-held")
wm.keymap.set("Control+Option+Shift+Y", resize)
wm.keymap.set("H", wm.cmd.resize("horizontal", "shrink"), { mode = "resize-held", repeatWhileHeld = true })
wm.keymap.set("Left Option+L", wm.cmd.resize("horizontal", "grow"), { repeatWhileHeld = true })
