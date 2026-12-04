local wm = omniwm
local move = wm.keymap.mode("move-once", { oneShot = true })
wm.keymap.set("Control+Option+Shift+U", move)
wm.keymap.set("H", wm.cmd.move("left"), { mode = "move-once" })
