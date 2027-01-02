-- Floating workspaces: every window on them floats, like on an ordinary desktop, and new ones do too.
-- Super + T changes the workspace you are on between floating and tiled. The others stay as they are.
local windows = require("windows")
local free, rules = {}, {}
local file = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/free-workspaces-" .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "")

-- New windows open at the size the app asks for, or had last time. The first is in the middle of the free part of the
-- screen, and each next one a little lower and to the right. Hyprland works that out before the window is drawn.
-- A window asks for its size before it is on a workspace, so this rule can't name one: it is on while you are on a
-- floating workspace.
local turn, opening = {}, nil
-- An app that was tiled last time asks for the whole screen, and gets a part of it.
local wide = "(window_w > monitor_w * 0.9 ? monitor_w * 0.6 : window_w)"
local high = "(window_h > monitor_h * 0.85 ? monitor_h * 0.7 : window_h)"
local function opens()
    local space, m = hl.get_active_workspace(), hl.get_active_monitor()
    local on = space ~= nil and free[space.id] == true
    if not on and not opening then return end
    local shift = on and (turn[space.id] or 0) % 5 * 44 or 0
    local r = m and type(m.reserved) == "table" and m.reserved or {}
    local top = (r.top or r[2] or 0) + (tonumber(hl.get_config("plugin.hyprbars.bar_height")) or 0)
    opening = hl.window_rule({
        name  = "free-open",
        match = { class = ".+", float = false },
        float = true,
        persistent_size = true,
        tag   = "+opens",
        size  = { wide, high },
        move  = {
            string.format("max(0, min(monitor_w - %s, (monitor_w - %s) / 2 + %d))", wide, wide, shift),
            string.format("max(%d, min(monitor_h - %s, (monitor_h + %d - %s) / 2 + %d))", top, high, top, high, shift),
        },
    })
    opening:set_enabled(on)
end
hl.on("workspace.active", opens)
hl.on("monitor.focused", opens)
hl.on("config.reloaded", opens)
-- A click chooses a window here. On a tiled workspace nothing overlaps, so there it can be the pointer.
local function calm(id, on)
    if not rules[id] and on then rules[id] = hl.window_rule({ name = "free-calm-" .. id, match = { class = ".+", workspace = tostring(id) }, no_follow_mouse = true }) end
    if rules[id] then rules[id]:set_enabled(on) end
end
local function keep()
    local out = io.open(file, "w")
    if not out then return end
    for id, on in pairs(free) do if on then out:write(id, "\n") end end
    out:close()
end
-- A reload of the settings starts this file again, so it reads what was floating.
local last = io.open(file)
if last then
    for line in last:lines() do local id = tonumber(line); if id then free[id] = true; calm(id, true) end end
    last:close()
else
    keep() -- so that the bar and the dock can watch it from the start
end

-- The one you choose with the keyboard comes to the front. After a click Hyprland does that itself.
hl.on("window.active", function(window)
    if window and window.floating and window.workspace and free[window.workspace.id] and not windows.tagged(window, "below") then
        hl.dispatch(hl.dsp.window.bring_to_top({ window = "address:" .. window.address }))
    end
end)

hl.on("window.open", function(window)
    local id = window and window.workspace and window.workspace.id
    if not id or id < 1 then return end
    -- Dialogs and small tools float by themselves, also on a tiled workspace, and have no tag.
    local ours = windows.tagged(window, "opens") or windows.tagged(window, "opens*")
    if ours then hl.dispatch(hl.dsp.window.tag({ tag = "+free", window = "address:" .. window.address })) end
    if free[id] then
        if not window.floating then windows.set(window, true, turn[id]) elseif not ours then return end
        turn[id] = (turn[id] or 0) + 1
        opens()
    elseif ours then windows.set(hl.get_window("address:" .. window.address), false) end -- it opened on another workspace
end)
hl.on("window.close", function(window)
    local id = window and window.workspace and window.workspace.id
    if not id or not free[id] then return end
    for _, w in ipairs(hl.get_windows() or {}) do if w.address ~= window.address and w.workspace and w.workspace.id == id then return end end
    turn[id] = 0
    opens()
end)

-- From one workspace to another it takes the way of the new one, once Hyprland has put it there.
hl.on("window.move_to_workspace", function(window)
    local id = window and window.workspace and window.workspace.id
    if not id or id < 1 or window.floating == (free[id] == true) then return end
    local at = "address:" .. window.address
    hl.timer(function()
        local now = hl.get_window(at)
        if not now or not now.workspace or now.workspace.id ~= id then return end
        if free[id] then windows.set(now, true) elseif windows.tagged(now, "free") then windows.set(now, false) end
    end, { timeout = 1, type = "oneshot" })
end)

require("common").free = function(id) return free[id] == true end
local function change(space, on)
    local id, n = space.id, 0
    free[id] = on or nil
    for _, window in ipairs(hl.get_windows() or {}) do
        if window.workspace and window.workspace.id == id and window.floating ~= on and (on or windows.tagged(window, "free")) then windows.set(window, on, n); n = n + 1 end
    end
    turn[id] = n
    calm(id, on)
    opens()
    keep()
    hl.exec_cmd("qs ipc call notch say " .. (on and "free" or "tiled") .. " '" .. (on and "Floating workspace" or "Tiled workspace") .. "'")
end
-- For a window that goes into a place on the screen (windows.lua): the others have to make room for it.
require("common").loosen = function(space) if space and space.id > 0 and not free[space.id] then change(space, true) end end
return function()
    local space = hl.get_active_workspace()
    if space and space.id > 0 then change(space, not free[space.id]) end
end
