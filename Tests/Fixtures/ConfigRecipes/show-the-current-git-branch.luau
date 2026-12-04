local project = "/Users/me/src/my-project"
omniwm.command("Show Git Branch", function()
    omniwm.launch({ "/usr/bin/git", "-C", project, "branch", "--show-current" }, function(result: ConfigLaunchResult)
        local branch = string.gsub(result.stdout, "%s+$", "")
        if result.status == "exited" and result.code == 0
            and not result.stdoutTruncated and #branch > 0 and #branch <= 512 and utf8.len(branch) then
            omniwm.notify(branch)
        else
            omniwm.notify("Couldn't read a Git branch.")
        end
    end)
end)
