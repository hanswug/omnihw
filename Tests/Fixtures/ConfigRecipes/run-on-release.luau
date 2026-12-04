local wm = omniwm
local review = wm.keymap.mode("review")
wm.keymap.set("Control+Option+Shift+R", review)
wm.keymap.set("H", wm.act.notify("Released H"), { mode = "review", onRelease = true })
