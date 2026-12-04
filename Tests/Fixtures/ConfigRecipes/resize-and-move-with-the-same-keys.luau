local wm = omniwm
local resize = wm.keymap.mode("resize")
local move = wm.keymap.mode("move")

wm.keymap.set("Control+Option+Shift+Y", resize)
wm.keymap.set("Control+Option+Shift+U", move)

wm.keymap.set("H", wm.cmd.resize("horizontal", "shrink"), { mode = "resize" })
wm.keymap.set("L", wm.cmd.resize("horizontal", "grow"), { mode = "resize" })
wm.keymap.set("H", wm.cmd.move("left"), { mode = "move" })
wm.keymap.set("L", wm.cmd.move("right"), { mode = "move" })
wm.keymap.set("Q", wm.cmd.exitKeyboardMode(), { mode = "move" })
