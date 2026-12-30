-- A new window keeps the keyboard for a moment. When the focus follows the pointer, the smallest movement of it would hand
-- what you type to the window that happens to lie below.
local before, turn = nil, 0
hl.on("window.open", function(window)
    local follow = tonumber(hl.get_config("input.follow_mouse"))
    if not window or not before and follow ~= 1 then return end
    before, turn = before or follow, turn + 1
    local mine = turn
    hl.config({ ["input.follow_mouse"] = 2 }) -- only a click chooses
    hl.timer(function()
        if turn ~= mine then return end
        hl.config({ ["input.follow_mouse"] = before })
        before = nil
    end, { timeout = 700, type = "oneshot" })
end)
-- The settings were read again, and with them this one.
hl.on("config.reloaded", function() before, turn = nil, turn + 1 end)
