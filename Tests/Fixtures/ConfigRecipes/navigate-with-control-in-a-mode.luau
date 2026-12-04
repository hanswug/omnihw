local wm = omniwm
local navigate = wm.keymap.mode("navigate")
wm.keymap.set("Control+Option+Shift+I", navigate)
wm.keymap.set("Control+H", wm.cmd.focus("left"), { mode = "navigate" })
wm.keymap.set("Control+L", wm.cmd.focus("right"), { mode = "navigate" })
