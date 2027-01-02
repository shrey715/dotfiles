-- Drag a free window to an edge: the sides take half of the screen, the corners a quarter, and the top all of it.
-- Near the top a strip shows more ways to divide the screen, and the part under the pointer is where the window goes.
-- quickshell/desk/Edge.qml shows where it would go. The title bars keep the mouse button to themselves, so this
-- watches the pointer: a window that moves along with it is being dragged, and one that stays behind was let go.
-- While the pointer rests, it is moved by a pixel and back at once, to see whether the window still comes along.
if edge_snap == false then return end

local windows = require("windows")
local held, zone, along, behind = nil, nil, 0, 0
local sizing            -- a window whose edge you pull
local cx, cy, wx, wy, ww, wh, of
local slow, fast
local still = 0
local line              -- the edge between windows in places that you pull (places.lua)

local function xy(v) return v.x or v[1], v.y or v[2] end
-- The strip: one small screen for each way, and its parts.
local ways = { { "left", "right" }, { "wideleft", "last" }, { "first", "wideright" }, { "first", "centre", "last" }, { "leftup", "rightup", "leftdown", "rightdown" } }
local parts = {
    left = { 0, 0, .5, 1 }, right = { .5, 0, .5, 1 }, wideleft = { 0, 0, .64, 1 }, last = { .64, 0, .36, 1 }, first = { 0, 0, .36, 1 }, wideright = { .36, 0, .64, 1 },
    centre = { .36, 0, .28, 1 }, leftup = { 0, 0, .5, .5 }, rightup = { .5, 0, .5, .5 }, leftdown = { 0, .5, .5, .5 }, rightdown = { .5, .5, .5, .5 },
}
local cells, picked, layout     -- while it is there
local wide, high, pad = 104, 62, 14
local function strip(m, on)
    if not on then
        if cells then cells, picked = nil, nil; hl.dispatch(hl.dsp.event("strip none")) end
        return
    end
    if cells then return end
    local w = m.transform % 2 == 1 and m.height / m.scale or m.width / m.scale
    local r = type(m.reserved) == "table" and m.reserved or {}
    local all = #ways * wide + (#ways + 1) * pad
    local x0, y0, out = math.floor(m.x + (w - all) / 2), math.floor(m.y + math.max(r.top or r[2] or 0, 8) + 8), {}
    cells = { x = x0, y = y0, w = all, h = high + 2 * pad }
    for i, way in ipairs(ways) do
        for _, spot in ipairs(way) do
            local p, x = parts[spot], x0 + pad + (i - 1) * (wide + pad)
            local c = { spot = spot, way = way, x = x + p[1] * wide, y = y0 + pad + p[2] * high, w = p[3] * wide, h = p[4] * high }
            cells[#cells + 1] = c
            out[#out + 1] = string.format("%.0f,%.0f,%.0f,%.0f", c.x, c.y, c.w, c.h)
        end
    end
    hl.dispatch(hl.dsp.event(string.format("strip %d,%d,%d,%d ", x0, y0, all, high + 2 * pad) .. table.concat(out, " ")))
end
local function pick(x, y)
    local now
    for i, c in ipairs(cells or {}) do if x >= c.x and x < c.x + c.w and y >= c.y and y < c.y + c.h then now = i end end
    if now ~= picked then picked = now; hl.dispatch(hl.dsp.event("pick " .. (now or 0))) end
    return now and cells[now]
end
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
    layout = nil
    if snap_strip ~= false then
        strip(m, y - m.y < h * 0.24 and math.abs(x - m.x - w / 2) < math.min(w / 2 - 40, 430) and (cells ~= nil or y - m.y < h * 0.14))
        local c = pick(x, y)
        if c then layout = c.way; return c.spot, m end
    end
    if l then return high and "leftup" or low and "leftdown" or "left", m end
    if r then return high and "rightup" or low and "rightdown" or "right", m end
    if t then return "all", m end
end
local function drop()
    local address, to = held, zone
    held, along, behind = nil, 0, 0
    strip(nil, false)
    if zone then show(nil) end
    if address then windows.dropped(address, to, to and layout) end
    layout = nil
end

local function holding(window, at)
    local m = hl.get_monitor_at_cursor()
    if not m then return true end
    local x = xy(window.at)
    hl.dispatch(hl.dsp.cursor.move({ x = at.x + (at.x < m.x + 40 and 1 or -1), y = at.y }))
    local now = hl.get_window("address:" .. window.address)
    local moved = now and xy(now.at) ~= x
    hl.dispatch(hl.dsp.cursor.move({ x = at.x, y = at.y }))
    return moved
end

local function sized()
    if not sizing then return end
    windows.stretch(sizing, true)
    sizing = nil
end

local quick
local function pull()
    local at = hl.get_cursor_pos()
    if not line then return quick:set_enabled(false) end
    if at.x == line.x and at.y == line.y then return end
    line.x, line.y = at.x, at.y
    windows.pull_line(line, at.x, at.y)
end
-- The press comes here before Hyprland sees it. Between windows in places it is ours, whatever the speed or the direction of
-- your hand: the line follows the pointer. Hyprland would pull one corner of one window.
local function press()
    local at = hl.get_cursor_pos()
    line = at and windows.grab(at.x, at.y)
    if not line then return end
    hl.config({ ["general.resize_on_border"] = false })
    hl.timer(function() hl.config({ ["general.resize_on_border"] = true }) end, { timeout = 1, type = "oneshot" })
    hl.dispatch(hl.dsp.event("assist none"))
    quick:set_enabled(true)
end
local function release()
    if not line then return false end
    local at, was = hl.get_cursor_pos(), line
    line = nil
    quick:set_enabled(false)
    windows.pull_line(was, at.x, at.y, true)
    cx = nil
    return true
end

local function follow()
    local at = hl.get_cursor_pos()
    if not at or line then return end
    local window = held and hl.get_window("address:" .. held) or hl.get_active_window()
    if not window or not window.floating or window.fullscreen > 0 then
        if held then held = nil; strip(nil, false); if zone then show(nil) end end
        cx = nil
        window = nil
    end
    -- Of another window nothing is known yet.
    if window and of ~= window.address then of, wx, ww, along = window.address, nil, nil, 0; if sizing and sizing ~= of then sized() end end
    local dx, dy = cx and at.x - cx or 0, cy and at.y - cy or 0
    if math.abs(dx) + math.abs(dy) < 1 then
        still = still + 1
        -- Over a place you can look at where it would go for as long as you hold it.
        if window and held and (zone or cells) and still % 4 == 0 and not holding(window, at) then drop() end
        if sizing and still == 12 then sized() end
        if still > 40 and not held then fast:set_enabled(false); slow:set_enabled(true) end
        if window then wx, wy = xy(window.at); ww, wh = xy(window.size) end
        cx, cy = at.x, at.y
        return
    end
    still = 0
    if window and cx and wx then
        local x, y = xy(window.at)
        local mx, my = x - wx, y - wy
        local w, h = xy(window.size)
        -- An edge that is pulled: the size changes, and with the left or the top one the place does too.
        local pulled = not held and ww and (math.abs(w - ww) + math.abs(h - wh) > 0)
        ww, wh = w, h
        if pulled or sizing == window.address then
            sizing, along, wx, wy, cx, cy = window.address, 0, x, y, at.x, at.y
            return windows.stretch(sizing)
        end
        local together = math.abs(mx - dx) + math.abs(my - dy) <= math.max(6, (math.abs(dx) + math.abs(dy)) * 0.5) and math.abs(mx) + math.abs(my) > 0
        if together then
            along, behind = along + 1, 0
            if along >= 3 and not held then held = window.address; windows.pull(held); hl.dispatch(hl.dsp.event("assist none")) end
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
    elseif window then wx, wy = xy(window.at); ww, wh = xy(window.size) end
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
quick = hl.timer(pull, { timeout = 16, type = "repeat" })
quick:set_enabled(false)
slow = hl.timer(wake, { timeout = 150, type = "repeat" })
slow:set_enabled(false)
-- Windows without our title bar, and Super + drag, do tell when the button is let go.
hl.bind("mouse:272", press, { non_consuming = true, transparent = true })
for _, button in ipairs({ "mouse:272", "mouse:273" }) do
    hl.bind(button, function() if release() then return end; if held then drop() end; sized() end, { release = true, non_consuming = true, ignore_mods = true, transparent = true })
end
