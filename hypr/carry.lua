-- Drag an app out of the dock to where its window is to open (quickshell/dock/Dock.qml). On a floating workspace that is at
-- the pointer, or in a half, a quarter or all of the screen at its edges. On a tiled one it shares the window under the
-- pointer. quickshell/desk/Edge.qml shows the place, as it does for windows (edges.lua).
local C, windows = require("common"), require("windows")
local K = {}
local eye, shown        -- looks at the pointer while an app is held, and what it said last
local waiting, rule     -- a place for a window that is about to open

local function gaps(which) local v = hl.get_config("general." .. which); return tonumber(type(v) == "table" and v.top or v) or 5 end
local function shares(window, at)
    local x, y = C.xy(window.at)
    local w, h = C.xy(window.size)
    local bar, gap = window.group and 38 or 0, gaps("gaps_in")   -- tiled windows have no title bar
    y, h = y - bar, h + bar
    -- Hyprland divides the longer side, and the half with the pointer is the new one's.
    if w > h then
        local first = at.x < x + w / 2
        return { first and x or x + w / 2 + gap, y, w / 2 - gap, h }, first and "left" or "right"
    end
    local first = at.y < y + h / 2
    return { x, first and y or y + h / 2 + gap, w, h / 2 - gap }, first and "up" or "down"
end
local function aim()
    local at, m = hl.get_cursor_pos(), hl.get_monitor_at_cursor()
    local space = m and m.active_workspace
    if not at or not space then return nil end
    local a = C.area(m)
    if C.free and C.free(space.id) then
        local w, h = m.width / m.scale, m.height / m.scale
        if m.transform % 2 == 1 then w, h = h, w end
        local l, r, t = at.x - m.x <= 12, m.x + w - at.x <= 12, at.y - m.y <= 12
        local high, low = at.y - m.y < h * .2, m.y + h - at.y < h * .2
        local spot = t and "all" or l and (high and "leftup" or low and "leftdown" or "left") or r and (high and "rightup" or low and "rightdown" or "right")
        if spot then return { spot = spot, monitor = m, space = space, rect = { windows.spot(spot, m, space.id) } } end
        w, h = math.floor(a.w * .56), math.floor(a.h * .66)
        return { monitor = m, space = space, free = true, rect = { math.floor(math.max(a.x + 8, math.min(at.x - w / 2, a.x + a.w - w - 8))), math.floor(math.max(a.y + 8, math.min(at.y - h / 2, a.y + a.h - h - 8))), w, h } }
    end
    local gap = gaps("gaps_out")
    local under, near
    for _, window in ipairs(hl.get_windows() or {}) do
        if window.mapped ~= false and not window.floating and window.workspace and window.workspace.id == space.id and window.address ~= K.moving then
            local x, y = C.xy(window.at)
            local w, h = C.xy(window.size)
            local dx, dy = math.max(x - at.x, 0, at.x - x - w), math.max(y - at.y, 0, at.y - y - h)
            if not near or dx * dx + dy * dy < near then near, under = dx * dx + dy * dy, window end
        end
    end
    if under and hl.get_config("general.layout") == "dwindle" then
        local rect, side = shares(under, at)
        return { monitor = m, space = space, beside = under.address, side = side, rect = rect }
    end
    return { monitor = m, space = space, rect = { a.x + gap, a.y + gap, a.w - 2 * gap, a.h - 2 * gap } }
end
local function show(place)
    local text = place and string.format("%.0f %.0f %.0f %.0f", place.rect[1], place.rect[2], place.rect[3], place.rect[4]) or "none"
    if text ~= shown then shown = text; hl.dispatch(hl.dsp.event("edge " .. text)) end
end

function K.stop()
    if eye then eye:set_enabled(false); eye = nil end
    show(nil)
    K.moving = nil
end
-- `moving` is a window that is open already and will come here.
function K.start(moving)
    K.stop()
    K.moving = moving
    eye = hl.timer(function() show(aim()) end, { timeout = 16, type = "repeat" })
end

-- Into its place, now that there is a window
local function settle(address, place)
    hl.timer(function()
        local window = hl.get_window("address:" .. address)
        if not window then return end
        if place.spot then return windows.dropped(address, place.spot) end
        if place.free then
            if window.floating then C.place(window, place.rect[1], place.rect[2], place.rect[3], place.rect[4]) end
            return
        end
        local other = place.beside and hl.get_window("address:" .. place.beside)
        if not other or window.floating then return end
        local x, y = C.xy(window.at)
        local ox, oy = C.xy(other.at)
        local wrong = (place.side == "left" and x > ox) or (place.side == "right" and x < ox) or (place.side == "up" and y > oy) or (place.side == "down" and y < oy)
        if wrong then hl.dispatch(hl.dsp.focus({ window = "address:" .. address })); hl.dispatch(hl.dsp.layout("swapsplit")) end
    end, { timeout = 30, type = "oneshot" })
end
local function forget() waiting = nil; if rule then rule:set_enabled(false); rule = nil end end

-- Let go: the window that is open comes here, or the next one of the app opens here. `names` are what it may call itself.
function K.drop(names)
    local place, moving = aim(), K.moving
    K.stop()
    if not place then return end
    if place.beside then hl.dispatch(hl.dsp.focus({ window = "address:" .. place.beside })) end
    if moving then
        local window = hl.get_window("address:" .. moving)
        if not window then return end
        if window.workspace and window.workspace.name == "special:minimized" then windows.back(moving, place.space)
        elseif not window.workspace or window.workspace.id ~= place.space.id then hl.dispatch(hl.dsp.window.move({ workspace = place.space.id, window = C.by(window), follow = false })) end
        hl.dispatch(hl.dsp.focus({ window = "address:" .. moving }))
        return hl.timer(function() settle(moving, place) end, { timeout = 60, type = "oneshot" })
    end
    forget()
    local mine = { place = place, names = {} }
    local regex = {}
    for _, name in ipairs(names) do mine.names[name:lower()] = true; regex[#regex + 1] = name:gsub("([^%w%s_-])", "\\%1") end
    waiting = mine
    if place.spot or place.free then
        -- It opens where it belongs, and doesn't go there afterwards.
        local bar = tonumber(hl.get_config("plugin.hyprbars.bar_height")) or 0
        local r, m = place.rect, place.monitor
        rule = hl.window_rule({ name = "carry", match = { class = "(?i)^(" .. table.concat(regex, "|") .. ")$" }, float = true, size = { r[3], r[4] - bar }, move = { r[1] - m.x, r[2] - m.y + bar } })
    end
    hl.timer(function() if waiting == mine then forget() end end, { timeout = 12000, type = "oneshot" })
end
hl.on("window.open", function(window)
    if not waiting or not window or not waiting.names[(window.class or ""):lower()] and not waiting.names[(window.initial_class or ""):lower()] then return end
    local place = waiting.place
    forget()
    settle(window.address, place)
end)
return K
