-- Floating windows, the way an ordinary desktop has them: Super + arrows puts them in halves and quarters, they can
-- be maximized side by side, kept above or below the others, and they come back to the place they had.
local M = {}

-- By address: the place a window was put in (spot, and where that began), and its own place before that.
-- It is written down, because a reload of the settings starts this file again.
local kept = {}
-- Neighbours share the line between them. Where you dragged one, by workspace and name; the others are where they belong.
local lines = {}
local notes = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/windows-" .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "")
local function note()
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
    if window and kept[window.address] then kept[window.address] = nil; note() end
end)

local function xy(v) return v.x or v[1], v.y or v[2] end
local function by(window) return "address:" .. window.address end
-- What the title bar takes above a window, and its tabs (hypr/look.lua: 28 high, with 5 around them).
local function above(window) return (titlebars and titlebars(window) or 0) + (window.group and 38 or 0) end
local function tagged(window, tag)
    for _, t in ipairs(type(window.tags) == "table" and window.tags or {}) do if t == tag then return true end end
    return false
end
M.tagged = tagged
local function tag(window, name, on) hl.dispatch(hl.dsp.window.tag({ tag = (on and "+" or "-") .. name, window = by(window) })) end

-- The screen without the bar at the top, as Hyprland counts it.
local function area(monitor)
    local m = monitor or hl.get_active_monitor()
    local w, h = m.width / m.scale, m.height / m.scale
    if m.transform % 2 == 1 then w, h = h, w end
    local r = type(m.reserved) == "table" and m.reserved or {}
    local left, top, right, bottom = r.left or r[1] or 0, r.top or r[2] or 0, r.right or r[3] or 0, r.bottom or r[4] or 0
    return { x = m.x + left, y = m.y + top, w = w - left - right, h = h - top - bottom }
end

-- With its title bar inside.
local function place(window, x, y, w, h)
    local bar = above(window)
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(w), y = math.floor(h - bar), window = by(window) }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(x), y = math.floor(y + bar), window = by(window) }))
end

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
local steps = {
    left  = { up = "leftup", down = "leftdown", rightup = "leftup", rightdown = "leftdown", left = "wideleft", wideleft = "first" }, -- again: two thirds, one third, half
    right = { up = "rightup", down = "rightdown", leftup = "rightup", leftdown = "rightdown", right = "wideright", wideright = "last" },
    up    = { left = "leftup", right = "rightup", leftdown = "left", rightdown = "right", up = "all" },
    down  = { left = "leftdown", right = "rightdown", leftup = "left", rightup = "right", all = "back", down = "back" },
}
-- Where a place is on a monitor. Maximized is all of it, and the others keep the gaps of tiled windows.
-- `id` is the workspace, whose lines may have been moved.
local function inner(monitor)
    local a, gap = area(monitor), tonumber((hl.get_config("general.gaps_out") or {}).top) or 10
    return { x = a.x + gap, y = a.y + gap, w = a.w - 2 * gap, h = a.h - 2 * gap }, gap / 2 -- and half of what is between two windows
end
local function at(line, id) return type(line) == "number" and line or lines[id] and lines[id][line] or rest[line] end
function M.spot(spot, monitor, id)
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

-- Hyprland maximizes one window on each workspace, and lets go of the one before. So here a window gets the whole
-- place, and `client` tells the app that it is maximized: it draws the right button, and can ask to go back.
local busy = false
local function say(window, on)
    if tagged(window, "max") ~= on then tag(window, "max", on) end
    if window.fullscreen_client == (on and 1 or 0) and window.fullscreen == 0 then return end
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = on and 1 or 0, action = "set", window = by(window) }))
end
local function put(window, spot, monitor)
    local id, was = window.address, busy
    local k = kept[id]
    busy = true
    if spot == "back" then
        if k and k.spot then
            say(window, false)
            local a = area(window.monitor)
            -- Back to a place as large as the screen would look like nothing happened.
            if k.w > a.w * .95 and k.h > a.h * .95 then k.w, k.h = math.floor(a.w * .6), math.floor(a.h * .72); k.x, k.y = math.floor(a.x + (a.w - k.w) / 2), math.floor(a.y + (a.h - k.h) / 2) end
            place(window, k.x, k.y, k.w, k.h)
            k.spot = nil
        end
    else
        if not k or not k.spot then
            local x, y = xy(window.at)
            local w, h = xy(window.size)
            k = { x = x, y = y - above(window), w = w, h = h + above(window) }
            kept[id] = k
        end
        local m = monitor or window.monitor
        local id = monitor and monitor.active_workspace and monitor.active_workspace.id or window.workspace and window.workspace.id
        -- A line that nobody else leans on goes back to where it belongs.
        for _, line in ipairs(spots[spot]) do
            if rest[line] and lines[id] and lines[id][line] then
                local used = false
                for _, o in ipairs(placed(id, window.address)) do used = used or uses(o.k.spot, line) end
                if not used then lines[id][line] = nil end
            end
        end
        local x, y, w, h = M.spot(spot, m, id)
        say(window, spot == "all")
        place(window, x, y, w, h)
        k.spot, k.at, k.wide = spot, math.floor(x), math.floor(w)
    end
    note()
    busy = was
end
-- Where it is now, or nothing when you moved it since.
local function where(window)
    local k = kept[window.address]
    if not k or not k.spot then return nil end
    if math.abs(xy(window.at) - k.at) > 3 or math.abs(xy(window.size) - k.wide) > 3 then
        busy = true
        say(window, false)
        busy = false
        k.spot = nil
        return nil
    end
    return k.spot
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
    local x, y, w, h = M.spot(k.spot, window.monitor, id)
    place(window, x, y, w, h)
    k.at, k.wide = math.floor(x), math.floor(w)
end
function M.stretch(address, done)
    local window = hl.get_window("address:" .. address)
    local k = window and kept[address]
    if not k or not k.spot or k.spot == "all" or link_snapped == false or not window.workspace or window.fullscreen > 0 then return end
    local id, a, half = window.workspace.id, inner(window.monitor)
    local s, x, y = spots[k.spot], xy(window.at)
    local w, h = xy(window.size)
    y, h = y - above(window), h + above(window)
    local ex, ey, ew, eh = M.spot(k.spot, window.monitor, id)
    local is, want = { x, y, x + w, y + h }, { ex, ey, ex + ew, ey + eh }
    local moved, off = {}, false
    for i, line in ipairs(s) do
        if math.abs(is[i] - want[i]) > 2 then
            if type(line) == "number" then off = off or math.abs(is[i] - want[i]) > 16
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
    -- One that can't get that small keeps its size, and the line gives way.
    for _, o in ipairs(off and {} or all) do
        local now, _, _, room = hl.get_window(by(o.window)), M.spot(o.k.spot, o.window.monitor, id)
        local more = now and xy(now.size) - math.floor(room) or 0
        local l = spots[o.k.spot]
        if more > 3 then
            local line, way = type(l[1]) == "string" and l[1] or l[3], type(l[1]) == "string" and -1 or 1
            if lines[id] and lines[id][line] then lines[id][line] = lines[id][line] + way * more / a.w; moved = { line }; follow() end
        end
    end
    if not off then lay(window, k, id) end
    for _, o in ipairs(all) do if stiff[o.window.address] then calm(o.window, nil) end end
    note()
end

-- After a window went into a place: which windows could fill the room next to it. quickshell/desk/Assist.qml asks.
local offered
local function offer(window, spot, layout, monitor)
    offered = nil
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
            local x, y, w, h = M.spot(to, m, space.id)
            offered = { spot = to, layout = layout, monitor = m.name }
            return hl.dispatch(hl.dsp.event(string.format("assist %.0f %.0f %.0f %.0f %s", x, y, w, h, table.concat(names, ","))))
        end
    end
end
function M.fill(address)
    local window, to = hl.get_window("address:" .. address), offered
    if not window or not to then return end
    put(window, to.spot)
    hl.dispatch(hl.dsp.focus({ window = by(window) }))
    offer(window, to.spot, to.layout)
end

-- Fullscreen, and back to what the window was before: maximized, kept above, or neither.
local was, settling = {}, {}
local function full(window, on)
    local before = busy
    busy = on or before
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = on and 2 or 0, client = on and 2 or 0, action = "set", window = by(window) }))
    busy = before
end
function M.fullscreen()
    local window = hl.get_active_window()
    if not window then return end
    local w = was[window.address]
    if window.fullscreen == 2 then
        full(window, false)
        if w and w.max and not window.floating then hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 1, client = 1, action = "set", window = by(window) })) end
        return
    end
    was[window.address] = { above = window.pinned, max = window.fullscreen == 1 }
    if window.pinned then M.above() end -- Hyprland doesn't do it with one that is kept above
    full(window, true)
end
-- An app that leaves fullscreen asks to be maximized as well, because it thinks it was. Hyprland leaves that out for
-- tiled windows, and this for floating ones.
local function settle(window)
    if not settling[window.address] then return false end
    local k, before = kept[window.address], busy
    busy = true
    say(window, k ~= nil and k.spot == "all")
    busy = before
    return true
end
-- The app hears of it before Hyprland does, so either of the two events below can be the first to see it.
local filled = {}
local function leave(window)
    local id, w = window.address, was[window.address]
    filled[id], was[id] = nil, nil
    if not window.floating then return end
    settling[id] = true
    hl.timer(function() settling[id] = nil end, { timeout = 500, type = "oneshot" })
    if kept[id] and kept[id].spot then put(window, kept[id].spot) end
    if w and w.above then
        hl.dispatch(hl.dsp.window.pin({ action = "enable", window = by(window) }))
        tag(window, "above", true)
    end
end
hl.on("window.close", function(window) if window then filled[window.address], was[window.address] = nil, nil end end)
hl.on("window.fullscreen", function(window)
    if not window then return end
    if window.fullscreen == 2 then filled[window.address] = true; return end
    if busy then return end
    if window.fullscreen == 0 then
        if filled[window.address] then leave(window) end
    elseif window.floating and not settle(window) then
        -- Hyprland maximized it already. First back, so that its own place is known.
        busy = true
        full(window, false)
        put(hl.get_window(by(window)), "all")
        busy = false
    end
end)
-- The button in an app's own title bar, or a video that fills the screen.
hl.on("window.update_rules", function(window)
    if busy or not window or not window.floating or window.fullscreen ~= 0 then return end
    if filled[window.address] then return leave(window) end
    local k, client = kept[window.address], window.fullscreen_client
    local all = k ~= nil and k.spot == "all"
    if client == (all and 1 or 0) then return end
    if client == 2 then full(window, true)
    elseif not settle(window) then put(window, client == 1 and "all" or "back") end
end)

-- A window you drag gets its own size back, at once when the pointer still holds its title bar then.
function M.pull(address)
    local window = hl.get_window("address:" .. address)
    local k = window and kept[address]
    if not k or not k.spot or hl.get_cursor_pos().x - xy(window.at) > k.w - 60 then return end
    busy = true
    say(window, false)
    hl.dispatch(hl.dsp.window.resize({ x = k.w, y = k.h - above(window), window = by(window) }))
    busy = false
    k.spot = nil
    note()
end
-- After dragging: into the place at the edge, or free.
function M.dropped(address, spot, layout)
    local window = hl.get_window("address:" .. address)
    if not window then return end
    if spot then
        local m = hl.get_monitor_at_cursor()
        put(window, spot, m)
        return offer(window, spot, layout, m)
    end
    local k = kept[address]
    if not k or not k.spot then return end
    local at, x, y = hl.get_cursor_pos(), xy(window.at)
    k.x, k.y = math.floor(at.x - k.w * (at.x - x) / xy(window.size)), y - above(window)
    put(window, "back")
end

function M.arrow(direction)
    return function()
        local window = hl.get_active_window()
        if not window or not window.floating then return hl.dispatch(hl.dsp.focus({ direction = direction })) end
        local to = steps[direction][where(window) or ""] or direction
        put(window, to)
        offer(window, to)
    end
end
function M.maximize()
    local window = hl.get_active_window()
    if not window then return end
    if not window.floating then return hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized" })) end
    put(window, where(window) == "all" and "back" or "all")
end
function M.restore()
    local window = hl.get_active_window()
    if not window then return end
    if window.floating then put(window, "back") elseif window.fullscreen == 1 then hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized" })) end
end

-- Between floating and tiled. It goes back to the place it had, and the first time to the middle, each next one a
-- little lower and to the right.
function M.set(window, on, nth)
    if window.pinned or window.floating == on then return end
    if window.fullscreen > 0 then hl.dispatch(hl.dsp.window.fullscreen({ mode = window.fullscreen == 2 and "fullscreen" or "maximized", window = by(window) })) end
    local k = kept[window.address]
    if not on then
        if where(window) then put(window, "back")
        else
            local x, y = xy(window.at)
            local w, h = xy(window.size)
            kept[window.address] = { x = x, y = y - above(window), w = w, h = h + above(window) }
            note()
        end
        tag(window, "free", false)
        tag(window, "below", false)
        return hl.dispatch(hl.dsp.window.float({ action = "disable", window = by(window) }))
    end
    hl.dispatch(hl.dsp.window.float({ action = "enable", window = by(window) }))
    tag(window, "free", true)
    window = hl.get_window(by(window))
    if not window then return end
    if k then return place(window, k.x, k.y, k.w, k.h) end
    local a, shift = area(window.monitor), (nth or 0) % 5 * 44
    local w, h = a.w * .6, a.h * .72
    place(window, math.min(a.x + (a.w - w) / 2 + shift, a.x + a.w - w), math.min(a.y + (a.h - h) / 2 + shift, a.y + a.h - h), w, h)
end
function M.float()
    local window = hl.get_active_window()
    if not window then return end
    if window.pinned then M.above() end
    M.set(hl.get_window(by(window)), not window.floating)
end

-- Above the others is Hyprland's own `pin`, which also shows the window on every workspace.
function M.above()
    local window = hl.get_active_window()
    if not window then return end
    if not window.floating then M.set(window, true) end
    tag(window, "below", false)
    hl.dispatch(hl.dsp.window.pin({ window = by(window) }))
    window = hl.get_window(by(window))
    if window then tag(window, "above", window.pinned) end
end
-- Below the others: it goes under them again whenever a click or the keyboard has raised it.
function M.lower(window)
    if window and window.floating and tagged(window, "below") then hl.dispatch(hl.dsp.window.alter_zorder({ mode = "bottom", window = by(window) })) end
end
-- Hyprland raises a window right after it was chosen, and on every click on its title bar, without a word about it.
-- So while you are in one that belongs below, this puts it back.
local below = hl.timer(function() M.lower(hl.get_active_window()) end, { timeout = 60, type = "repeat" })
below:set_enabled(false)
function M.below()
    local window = hl.get_active_window()
    if not window or not window.floating then return end
    if window.pinned then M.above() end
    local on = not tagged(window, "below")
    tag(window, "below", on)
    below:set_enabled(on)
    M.lower(hl.get_window(by(window)))
end
local function watch(window)
    local on = window ~= nil and tagged(window, "below")
    below:set_enabled(on)
    if on then hl.timer(function() M.lower(hl.get_active_window()) end, { timeout = 1, type = "oneshot" }) end
end
hl.on("window.active", watch)
hl.on("config.reloaded", function() watch(hl.get_active_window()) end)

-- Out of the way until the dock or Alt + Tab brings it back. Hyprland can't minimize, so this is a hidden workspace.
function M.minimize(address)
    local window = address and hl.get_window("address:" .. address) or hl.get_active_window()
    if window then hl.dispatch(hl.dsp.window.move({ workspace = "special:minimized", window = by(window), silent = true, follow = false })) end
end
function M.back(address)
    local space = hl.get_active_workspace()
    if not space then return end
    hl.dispatch(hl.dsp.window.move({ workspace = space.id, window = "address:" .. address }))
    hl.dispatch(hl.dsp.focus({ window = "address:" .. address }))
end

-- The menu of a window, where the window is: Alt + F3, or the button in its title bar. What that bar has buttons
-- for isn't in the menu again.
function M.menu(x, y)
    local window = hl.get_active_window()
    if not window then return end
    local wx, wy = xy(window.at)
    local bar = window.floating and above(window) > 0
    hl.exec_cmd(string.format("qs ipc call window menu %d %d %s", math.floor(x or wx + 8), math.floor(y or wy + 8), bar and "bar" or "all"))
end
-- From the button in the title bar, under the pointer.
function M.menu_here()
    local at = hl.get_cursor_pos()
    if at then M.menu(at.x - 20, at.y + 16) end
end

-- ---- title bars, from the package hyprland-plugin-hyprbars

local file = plugin_file or "/usr/lib/x86_64-linux-gnu/hyprland/plugins/libhyprbars.so"
local found = io.open(file)
if found then
    found:close()
    pcall(hl.plugin.load, file)
end
if hl.plugin.hyprbars then
    -- The title in the middle, and round buttons with only the last one red. Called at the end, with your settings.
    local height = 38
    function dress_bars(o)
        local ground, ink, tint, plain = o.ground or "rgb(000000)", o.ink or "rgb(f4f4f2)", o.tint or "rgb(f2383c)", o.raised or "rgb(262626)"
        height = o.height or 38
        local doubles = { maximize = "maximize()", minimize = "minimize()", float = "float()" }
        hl.config({ plugin = { hyprbars = {
            bar_height = height, bar_color = ground, ["col.text"] = ink, bar_title_enabled = o.title ~= false,
            bar_text_font = "Inter,Inter Variable,JetBrainsMono Nerd Font", bar_text_size = o.size or 11, bar_text_weight = "semibold", bar_text_align = o.align or "center",
            bar_buttons_alignment = o.side or "right", bar_padding = 12, bar_button_padding = 8, bar_part_of_window = true, bar_precedence_over_border = true,
            inactive_button_color = plain, on_double_click = doubles[o.double or "maximize"] and "hyprctl eval 'require(\"windows\")." .. doubles[o.double or "maximize"] .. "'" or "",
        } } })
        -- The title of a window that is kept above the others has the accent.
        hl.window_rule({ name = "bar-above", match = { tag = "above" }, ["hyprbars:title_color"] = tint })
        local size = math.max(12, math.floor(height * 0.53))
        local kinds = {
            close    = { tint,  ground, "󰅖", "hyprctl dispatch 'hl.dsp.window.close()'" },
            maximize = { plain, ink,    "󰝤", "hyprctl eval 'require(\"windows\").maximize()'" },
            minimize = { plain, ink,    "󰍴", "hyprctl eval 'require(\"windows\").minimize()'" },
            menu     = { plain, ink,    "󰇘", "hyprctl eval 'require(\"windows\").menu_here()'" },
            above    = { plain, ink,    "󰐃", "hyprctl eval 'require(\"windows\").above()'" },
            below    = { plain, ink,    "󰁅", "hyprctl eval 'require(\"windows\").below()'" },
            tile     = { plain, ink,    "󰕰", "hyprctl eval 'require(\"windows\").float()'" },
        }
        -- They are given from the outside to the inside.
        for _, name in ipairs(o.buttons or { "close", "maximize", "minimize", "above", "menu" }) do
            local k = kinds[name]
            if k then hl.plugin.hyprbars.add_button({ bg_color = k[1], fg_color = k[2], size = size, icon = k[3], action = k[4] }) end
        end
    end
    hl.window_rule({ name = "bar-behind", match = { focus = false }, ["hyprbars:title_color"] = "rgb(6e6e6c)" })

    -- Tiled windows don't need one.
    hl.window_rule({ name = "no-bar-tiled", match = { float = false }, ["hyprbars:no_bar"] = "1" })

    -- KDE asks every app whether it draws its own bar. Hyprland keeps the answer to itself, so this looks at what the
    -- app is made with when it first opens, and remembers it. What you chose in the window menu counts more.
    local rules, own = {}, {}
    local seen  = (os.getenv("XDG_CACHE_HOME") or os.getenv("HOME") .. "/.cache") .. "/titlebars"
    local yours = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/desktop/titlebars"

    local function know(class, has)
        own[class] = has
        if has and not rules[class] then
            local exact = "^" .. class:gsub("[%.%+%-%*%?%[%]%^%$%(%)%%{}|\\]", "\\%0") .. "$"
            rules[class] = hl.window_rule({ name = "no-bar-" .. class, match = { class = exact }, ["hyprbars:no_bar"] = "1" })
        end
        if rules[class] then rules[class]:set_enabled(has) end
    end
    local function read(path)
        local file = io.open(path)
        if not file then return end
        for line in file:lines() do
            local has, class = line:match("^(%a+) (.+)$")
            if class then know(class, has == "own") end
        end
        file:close()
    end
    local function write(path, class, has)
        local lines, old = {}, io.open(path)
        if old then for line in old:lines() do if line:match("^%a+ (.+)$") ~= class then lines[#lines + 1] = line end end old:close() end
        lines[#lines + 1] = (has and "own " or "none ") .. class
        local file = io.open(path, "w")
        if file then file:write(table.concat(lines, "\n"), "\n"); file:close() end
    end
    read(seen)
    read(yours)

    -- Apps on the engine of Chrome (VS Code, Discord, Spotify), or on libadwaita of GNOME, bring a bar.
    local function guess(window)
        local name = window.class:lower()
        for _, known in ipairs({ "^org%.gnome", "remmina", "quickshell", "jetbrains", "steam", "firefox", "^crx_" }) do if name:find(known) then return true end end
        local maps = io.open("/proc/" .. window.pid .. "/maps")
        if not maps then return false end
        local folder
        for line in maps:lines() do
            local path = line:match("%s(/.+)$")
            if path then
                folder = folder or path:match("^(.*/)")
                if path:find("libadwaita-1", 1, true) or path:find("libgtk-4", 1, true) or path:find("icudtl.dat", 1, true) or path:find("libffmpeg.so", 1, true) then maps:close() return true end
            end
        end
        maps:close()
        local engine = folder and (io.open(folder .. "icudtl.dat") or io.open("/proc/" .. window.pid .. "/root" .. folder .. "icudtl.dat"))
        if engine then engine:close() end
        return engine ~= nil
    end
    titlebars = function(window)
        if window.class == "" then return 0 end
        if own[window.class] == nil then
            local has = guess(window)
            know(window.class, has)
            write(seen, window.class, has)
        end
        return own[window.class] and 0 or height
    end
    hl.on("window.open_early", function(window) if window then titlebars(window) end end)
    hl.on("window.open", function(window) if window then titlebars(window) end end)
    -- From the window menu: a bar, or none, for this app.
    function M.bar()
        local window = hl.get_active_window()
        if not window or window.class == "" then return end
        local has = titlebars(window) > 0 -- it has ours now, so take it away
        know(window.class, has)
        write(yours, window.class, has)
    end
end

return M
