-- The places a floating window can be put in: halves, quarters, thirds. Neighbors share the line between them, and when
-- you resize one, the others follow. hypr/windows.lua puts windows there, and hypr/edges.lua does when you drag one.
local C = require("common")
local xy, by, above, area, place = C.xy, C.by, C.above, C.area, C.place
local P = {}

-- By address: the place a window was put in (spot, and where that began), and its own place before that.
-- It is written down, because a reload of the settings starts this file again.
local kept = {}
P.kept = kept
-- Neighbours share the line between them. Where you dragged one, by workspace and name; the others are where they belong.
local lines = {}
local notes = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/windows-" .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "")
function P.note()
    local out = io.open(notes, "w")
    if not out then return end
    for address, k in pairs(kept) do out:write(string.format("%s %s %d %d %d %d %d %d\n", address, k.spot or "-", k.at or 0, k.wide or 0, k.x, k.y, k.w, k.h)) end
    for id, of in pairs(lines) do for name, v in pairs(of) do out:write(string.format("line %d %s %.5f\n", id, name, v)) end end
    out:close()
end
local last = io.open(notes)
if last then
    for line in last:lines() do
        local address, spot, at, wide, x, y, w, h = line:match("^(%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+)$")
        local id, name, v = line:match("^line (%-?%d+) (%a+) ([%d.]+)$")
        if id then id = tonumber(id); lines[id] = lines[id] or {}; lines[id][name] = tonumber(v) end
        if address then kept[address] = { spot = spot ~= "-" and spot or nil, at = tonumber(at), wide = tonumber(wide), x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h) } end
    end
    last:close()
end
hl.on("window.close", function(window)
    if window and kept[window.address] then kept[window.address] = nil; P.note() end
end)

-- From where to where each place goes: left, top, right, bottom. A name is a line that windows side by side share.
local rest = { x = .5, a = 1 / 3, b = 2 / 3, y = .5, yl = .5, yr = .5 }
local spots = {
    all = { 0, 0, 1, 1 }, left = { 0, 0, "x", 1 }, right = { "x", 0, 1, 1 }, up = { 0, 0, 1, "y" }, down = { 0, "y", 1, 1 },
    leftup = { 0, 0, "x", "yl" }, leftdown = { 0, "yl", "x", 1 }, rightup = { "x", 0, 1, "yr" }, rightdown = { "x", "yr", 1, 1 },
    first = { 0, 0, "a", 1 }, centre = { "a", 0, "b", 1 }, last = { "b", 0, 1, 1 }, wideleft = { 0, 0, "b", 1 }, wideright = { "a", 0, 1, 1 },
}
-- What fills the rest of the screen next to each. The first one with room is offered.
local others = {
    left = { "right", "rightup", "rightdown" }, right = { "left", "leftup", "leftdown" }, up = { "down" }, down = { "up" },
    leftup = { "leftdown", "right", "rightup", "rightdown" }, leftdown = { "leftup", "right", "rightup", "rightdown" },
    rightup = { "rightdown", "left", "leftup", "leftdown" }, rightdown = { "rightup", "left", "leftup", "leftdown" },
    wideleft = { "last" }, wideright = { "first" }, first = { "wideright", "centre", "last" }, last = { "wideleft", "centre", "first" }, centre = { "first", "last" },
}
-- Where a place is on a monitor. Maximized is all of it, and the others keep the gaps of tiled windows.
-- `id` is the workspace, whose lines may have been moved.
local function inner(monitor)
    local a, gap = area(monitor), tonumber((hl.get_config("general.gaps_out") or {}).top) or 10
    return { x = a.x + gap, y = a.y + gap, w = a.w - 2 * gap, h = a.h - 2 * gap }, gap / 2 -- and half of what is between two windows
end
local function at(line, id) return type(line) == "number" and line or lines[id] and lines[id][line] or rest[line] end
function P.known(spot) return spots[spot] ~= nil end
function P.spot(spot, monitor, id)
    if spot == "all" then local a = area(monitor); return a.x, a.y, a.w, a.h end
    local a, half = inner(monitor)
    local s, m = spots[spot], monitor or hl.get_active_monitor()
    id = id or m and m.active_workspace and m.active_workspace.id
    local l, t, r, b = at(s[1], id), at(s[2], id), at(s[3], id), at(s[4], id)
    local x, y = a.x + a.w * l + (l > 0 and half or 0), a.y + a.h * t + (t > 0 and half or 0)
    return x, y, a.x + a.w * r - (r < 1 and half or 0) - x, a.y + a.h * b - (b < 1 and half or 0) - y
end
-- The windows in a place on a workspace, without one of them
local function placed(id, but)
    local all = {}
    for _, w in ipairs(hl.get_windows() or {}) do
        local k = kept[w.address]
        if w.address ~= but and k and k.spot and k.spot ~= "all" and w.floating and w.workspace and w.workspace.id == id then all[#all + 1] = { window = w, k = k } end
    end
    return all
end
local function uses(spot, line) for _, l in ipairs(spots[spot]) do if l == line then return true end end return false end

-- Before a window goes into a place: a line that nobody else leans on goes back to where it belongs.
function P.relax(id, spot, but)
    for _, line in ipairs(spots[spot]) do
        if rest[line] and lines[id] and lines[id][line] then
            local used = false
            for _, o in ipairs(placed(id, but)) do used = used or uses(o.k.spot, line) end
            if not used then lines[id][line] = nil end
        end
    end
end

-- While you resize a window that is in a place, its neighbours follow the edge they share. When it is `done`, all of
-- them get the exact gaps back. Pulling an edge of the screen instead takes the window out of its place.
local least = .12
local pulled = {} -- the lines that move. Magnetic edges shift the others by up to 12.
local stiff = {} -- windows that move without an animation meanwhile
local function calm(window, on)
    if stiff[window.address] == on then return end
    stiff[window.address] = on
    hl.dispatch(hl.dsp.window.set_prop({ prop = "no_anim", value = on and "1" or "unset", window = by(window) }))
end
local function lay(window, k, id)
    local x, y, w, h = P.spot(k.spot, window.monitor, id)
    place(window, x, y, w, h)
    k.at, k.wide = math.floor(x), math.floor(w)
end
-- One that can't get as small as its place keeps its size, and the line gives way. `need` has the sizes that are known;
-- without it, the windows are asked.
local function give(all, moved, id, need)
    local again = false
    for _, o in ipairs(all) do
        local now = hl.get_window(by(o.window))
        if now then
            local a, s = inner(now.monitor), spots[o.k.spot]
            local _, _, rw, rh = P.spot(o.k.spot, now.monitor, id)
            local w, h = xy(now.size)
            if need then local n = need[now.address] or {}; w, h = n.w or 0, n.h or 0 end
            for i, line in ipairs(s) do
                local more = i % 2 == 1 and w - math.floor(rw) or i % 2 == 0 and h + above(now) - math.floor(rh) or 0
                if moved[line] and more > 3 then
                    lines[id][line] = lines[id][line] + (i > 2 and 1 or -1) * more / (i % 2 == 1 and a.w or a.h)
                    again = true
                end
            end
        end
    end
    return again
end
-- The lines under a point between windows that are in places, or nothing. At a crossing that is more than one.
local reach = 17 -- as far as Hyprland takes a click for one on the border
function P.grab(x, y)
    local m = hl.get_monitor_at_cursor()
    local space = m and m.active_workspace
    if link_snapped == false or not space then return end
    for _, w in ipairs(hl.get_windows() or {}) do
        if w.workspace and (w.workspace.id == space.id or w.pinned) and not w.hidden then
            local wx, wy = xy(w.at)
            local ww, wh = xy(w.size)
            if w.fullscreen > 0 or x >= wx and x < wx + ww and y >= wy - above(w) and y < wy + wh then return end
        end
    end
    local a, held = inner(m), nil
    for _, o in ipairs(placed(space.id, nil)) do
        local wx, wy = xy(o.window.at)
        local ww, wh = xy(o.window.size)
        local up = above(o.window)
        -- One that you moved since isn't in its place any more.
        local ex, ey = P.spot(o.k.spot, m, space.id)
        if math.abs(wx - ex) > 24 or math.abs(wy - up - ey) > 24 then o.k.spot = nil; goto next end
        local edges = { wx, wy - up, wx + ww, wy + wh }
        for i, line in ipairs(spots[o.k.spot]) do
            local upright = i % 2 == 1
            local here, from, to = upright and x or y, upright and edges[2] or edges[1], upright and edges[4] or edges[3]
            local along = upright and y or x
            if rest[line] and math.abs(here - edges[i]) <= reach and along > from - reach and along < to + reach then
                held = held or { id = space.id, monitor = m.name, lines = {} }
                held.lines[line] = held.lines[line] or { upright = upright, off = here - (upright and a.x + a.w * at(line, space.id) or a.y + a.h * at(line, space.id)) }
            end
        end
        ::next::
    end
    return held
end
-- They go where the pointer is, and every window beside them follows, until you let go.
function P.pull(held, x, y, done)
    local m = hl.get_monitor(held.monitor)
    if not m then return end
    local id, a, all, moved = held.id, inner(m), {}, {}
    lines[id] = lines[id] or {}
    for line, l in pairs(held.lines) do
        local v = l.upright and (x - l.off - a.x) / a.w or (y - l.off - a.y) / a.h
        local low, high = least, 1 - least
        if line == "a" then high = at("b", id) - least elseif line == "b" then low = at("a", id) + least end
        lines[id][line] = math.max(low, math.min(high, v))
        moved[line] = true
    end
    for _, o in ipairs(placed(id, nil)) do
        for line in pairs(moved) do if uses(o.k.spot, line) then all[#all + 1] = o; break end end
    end
    -- An app says a moment later that it can't be that small. From then on the line stops there.
    held.need, held.asked = held.need or {}, held.asked or {}
    for _, o in ipairs(all) do
        local is, was = held.need[o.window.address] or {}, held.asked[o.window.address]
        local w, h = xy(o.window.size)
        if was and w > was.w + 3 then is.w = w end
        if was and h > was.h + 3 then is.h = h end
        held.need[o.window.address] = is
    end
    give(all, moved, id, held.need)
    for _, o in ipairs(all) do
        calm(o.window, true)
        lay(o.window, o.k, id)
        local _, _, w, h = P.spot(o.k.spot, m, id)
        held.asked[o.window.address] = { w = math.floor(w), h = math.floor(h - above(o.window)) }
    end
    if not done then return end
    local function settle(last)
        return function()
            if give(all, moved, id) then for _, o in ipairs(all) do if hl.get_window(by(o.window)) then lay(o.window, o.k, id) end end end
            if not last then return end
            for _, o in ipairs(all) do if hl.get_window(by(o.window)) then calm(o.window, nil) end end
            P.note()
        end
    end
    hl.timer(settle(false), { timeout = 70, type = "oneshot" })
    hl.timer(settle(true), { timeout = 260, type = "oneshot" })
end
function P.stretch(address, done)
    local window = hl.get_window("address:" .. address)
    local k = window and kept[address]
    if not k or not k.spot or k.spot == "all" or link_snapped == false or not window.workspace or window.fullscreen > 0 then return end
    local id, a, half = window.workspace.id, inner(window.monitor)
    local s, x, y = spots[k.spot], xy(window.at)
    local w, h = xy(window.size)
    y, h = y - above(window), h + above(window)
    local ex, ey, ew, eh = P.spot(k.spot, window.monitor, id)
    local is, want = { x, y, x + w, y + h }, { ex, ey, ex + ew, ey + eh }
    -- Hyprland pulls a corner, so the other direction always moves a little too. What moves more is what you mean.
    local moved, off, out, own = {}, false, 0, 0
    for i, line in ipairs(s) do
        local far = math.abs(is[i] - want[i])
        if type(line) == "number" then out = math.max(out, far) else own = math.max(own, far) end
    end
    for i, line in ipairs(s) do
        if math.abs(is[i] - want[i]) > 2 then
            if type(line) == "number" then off = out > 16 and out > own
            elseif pulled[line] or math.abs(is[i] - want[i]) > 13 then
                pulled[line] = true
                local v = i % 2 == 1 and (is[i] - a.x + (i < 3 and -half or half)) / a.w or (is[i] - a.y + (i < 3 and -half or half)) / a.h
                local low, high = least, 1 - least
                if line == "a" then high = at("b", id) - least elseif line == "b" then low = at("a", id) + least end
                lines[id] = lines[id] or {}
                lines[id][line] = math.max(low, math.min(high, v))
                moved[#moved + 1] = line
            end
        end
    end
    local all = placed(id, address)
    local function follow()
        for _, o in ipairs(all) do
            for _, line in ipairs(moved) do if uses(o.k.spot, line) then if not done then calm(o.window, true) end; lay(o.window, o.k, id); break end end
        end
    end
    if off then if done then k.spot = nil end else follow() end
    if not done then return end
    pulled = {}
    local set = {}
    for _, line in ipairs(moved) do set[line] = true end
    if not off and give(all, set, id) then follow() end
    if not off then lay(window, k, id) end
    for _, o in ipairs(all) do if stiff[o.window.address] then calm(o.window, nil) end end
    P.note()
end

-- After a window went into a place: which windows could fill the room next to it. quickshell/desk/Assist.qml asks.
function P.offer(window, spot, layout, monitor)
    P.offered = nil
    if snap_assist == false or spot == "all" or spot == "back" then return end
    local m = monitor or window.monitor
    local space = m and m.active_workspace
    if not space then return end
    local taken, free, went = placed(space.id, nil), {}, {}
    for _, o in ipairs(taken) do went[o.window.address] = true end
    if not went[window.address] then taken[#taken + 1] = { k = { spot = spot } } end
    for _, w in ipairs(hl.get_windows() or {}) do
        if w.workspace and w.workspace.id == space.id and w.address ~= window.address and w.floating and not w.pinned and not went[w.address] and w.fullscreen == 0 and not w.hidden then free[#free + 1] = w end
    end
    if #free == 0 then return end
    local function room(to)
        local s = spots[to]
        for _, o in ipairs(taken) do
            local t = spots[o.k.spot]
            if at(s[1], space.id) < at(t[3], space.id) - .01 and at(s[3], space.id) > at(t[1], space.id) + .01 and at(s[2], space.id) < at(t[4], space.id) - .01 and at(s[4], space.id) > at(t[2], space.id) + .01 then return false end
        end
        return true
    end
    for _, to in ipairs(layout or others[spot] or {}) do
        if to ~= spot and room(to) then
            table.sort(free, function(p, q) return p.focus_history_id < q.focus_history_id end)
            local names = {}
            for i, w in ipairs(free) do names[i] = w.address end
            local x, y, w, h = P.spot(to, m, space.id)
            P.offered = { spot = to, layout = layout, monitor = m.name }
            return hl.dispatch(hl.dsp.event(string.format("assist %.0f %.0f %.0f %.0f %s", x, y, w, h, table.concat(names, ","))))
        end
    end
end

return P
