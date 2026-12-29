-- Some apps ask a question in a window of its own and take the focus back whenever you leave it, but don't tell Hyprland that
-- it comes first: Claude, for example, and others made with Electron. Hyprland carries the pointer along with the focus, so
-- it was pulled into the question again and again. Until such a question is closed, the pointer stays where you move it, and
-- the window behind doesn't get the focus from it.
local windows = require("windows")
local tagged = windows.tagged
local function tag(address, on) hl.dispatch(hl.dsp.window.tag({ tag = (on and "+" or "-") .. "asks", window = "address:" .. address })) end
hl.window_rule({ name = "asks", match = { tag = "asks" }, no_follow_mouse = true })
-- This file starts again when the settings are reloaded.
for _, window in ipairs(hl.get_windows()) do if tagged(window, "asks") then tag(window.address, false) end end

local asking = {}  -- a question, and the window behind it
local left         -- the window that had the focus a moment ago, and where the pointer was
local function inside(at, window) return at.x >= window.at.x and at.y >= window.at.y and at.x <= window.at.x + window.size.x and at.y <= window.at.y + window.size.y end
local function middle(at, window) return math.abs(at.x - window.at.x - window.size.x / 2) < 3 and math.abs(at.y - window.at.y - window.size.y / 2) < 3 end

hl.on("window.active", function(window)
    if not window then return end
    local from, at = left, hl.get_cursor_pos()
    local now = { address = window.address, pid = window.pid, at = at }
    left = now
    hl.timer(function() if left == now then left = nil end end, { timeout = 250, type = "oneshot" })
    if not from or not at or not from.at or from.pid ~= window.pid or from.address == window.address or not window.floating or asking[window.address] or inside(from.at, window) then return end
    -- You may have gone there yourself. Then the pointer is in it, and not exactly in its middle.
    hl.timer(function()
        local question, here = hl.get_window("address:" .. now.address), hl.get_cursor_pos()
        if not question or not here or inside(here, question) and not middle(here, question) then return end
        asking[now.address] = from.address
        tag(from.address, true)
        hl.config({ ["cursor.no_warps"] = true })
        if middle(here, question) then hl.dispatch(hl.dsp.cursor.move({ x = from.at.x, y = from.at.y })) end
    end, { timeout = 5, type = "oneshot" })
end)
hl.on("window.close", function(window)
    local behind = window and asking[window.address]
    if not behind then return end
    asking[window.address] = nil
    for _, other in pairs(asking) do if other == behind then behind = nil end end
    if behind and hl.get_window("address:" .. behind) then tag(behind, false) end
    if not next(asking) then hl.config({ ["cursor.no_warps"] = false }) end
end)
