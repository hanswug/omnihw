local wm = omniwm
local chat = { "com.tinyspeck.slackmacgap", "com.hnc.Discord", "ru.keepcoder.Telegram" }
for _, bundleId in chat do
    wm.rule { bundleId = bundleId, scratchpad = 2 }
end
wm.keymap.set("Control+Option+Shift+C", wm.cmd.scratchpad("toggle", 2))
