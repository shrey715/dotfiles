-- Drag a free window to an edge: the sides take half of the screen, the corners a quarter, and the top all of it.
-- quickshell/desk/Edge.qml shows where it would go. The title bars keep the mouse button to themselves, so this
-- watches the pointer: a window that moves along with it is being dragged, and one that stays behind was let go.
if edge_snap == false then return end

local windows = require("windows")
local held, zone, along, behind = nil, nil, 0, 0
local cx, cy, wx, wy
local slow, fast
local still = 0

local function xy(v) return v.x or v[1], v.y or v[2] end
local function show(z, m)
    zone = z
    local text = "none"
    if z then local x, y, w, h = windows.spot(z, m); text = string.format("%.0f %.0f %.0f %.0f", x, y, w, h) end
    hl.dispatch(hl.dsp.event("edge " .. text))
end
local function where(x, y)
    local m = hl.get_monitor_at_cursor()
    if not m then return nil end
    local w, h = m.width / m.scale, m.height / m.scale
    if m.transform % 2 == 1 then w, h = h, w end
    local l, r, t, b = x - m.x <= 2, m.x + w - x <= 3, y - m.y <= 2, m.y + h - y <= 3
    local high, low = y - m.y < h * 0.2, m.y + h - y < h * 0.2
    if l then return high and "leftup" or low and "leftdown" or "left", m end
    if r then return high and "rightup" or low and "rightdown" or "right", m end
    if t then return "all", m end
end
local function drop()
    local address, to = held, zone
    held, along, behind = nil, 0, 0
    if zone then show(nil) end
    if address then windows.dropped(address, to) end
end

local function follow()
    local at = hl.get_cursor_pos()
    if not at then return end
    local window = held and hl.get_window("address:" .. held) or hl.get_active_window()
    if not window or not window.floating or window.fullscreen > 0 then
        if held then held = nil; if zone then show(nil) end end
        cx = nil
        window = nil
    end
    local dx, dy = cx and at.x - cx or 0, cy and at.y - cy or 0
    if math.abs(dx) + math.abs(dy) < 1 then
        still = still + 1
        -- Resting at an edge puts it there. If you still hold it and go on, it has its own size again.
        if held and zone and still == 10 then drop() end
        if still > 40 and not held then fast:set_enabled(false); slow:set_enabled(true) end
        if window then wx, wy = xy(window.at) end
        cx, cy = at.x, at.y
        return
    end
    still = 0
    if window and cx and wx then
        local x, y = xy(window.at)
        local mx, my = x - wx, y - wy
        local together = math.abs(mx - dx) + math.abs(my - dy) <= math.max(6, (math.abs(dx) + math.abs(dy)) * 0.5) and math.abs(mx) + math.abs(my) > 0
        if together then
            along, behind = along + 1, 0
            if along >= 3 and not held then held = window.address; windows.pull(held) end
        elseif mx == 0 and my == 0 then
            behind = behind + 1
            if not held then along = 0 end
        end
        wx, wy = x, y
        if held then
            -- Once it stays behind, the pointer says nothing about where it was let go.
            if behind >= 2 then drop()
            elseif behind == 0 then
                local z, m = where(at.x, at.y)
                if z ~= zone then show(z, m) end
            end
        end
    elseif window then wx, wy = xy(window.at) end
    cx, cy = at.x, at.y
end
local function wake()
    local at = hl.get_cursor_pos()
    if at and cx and at.x == cx and at.y == cy then return end
    still = 0
    slow:set_enabled(false)
    fast:set_enabled(true)
end
fast = hl.timer(follow, { timeout = 25, type = "repeat" })
slow = hl.timer(wake, { timeout = 150, type = "repeat" })
slow:set_enabled(false)
-- Windows without our title bar, and Super + drag, do tell when the button is let go.
hl.bind("mouse:272", function() if held then drop() end end, { release = true, non_consuming = true, ignore_mods = true, transparent = true })
