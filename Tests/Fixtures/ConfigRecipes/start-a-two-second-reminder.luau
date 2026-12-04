local pending: ConfigTimer? = nil
omniwm.command("Remind me after a pause", function()
    if pending and pending.rearm(2) then
        return
    end
    pending = omniwm.timer({ afterSeconds = 2 }, function()
        pending = nil
        omniwm.notify("Ready")
    end)
end)
