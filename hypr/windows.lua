-- Floating windows, the way an ordinary desktop has them: Super + arrows puts them in halves and quarters, they can
-- be maximized side by side, kept above or below the others, and they come back to the place they had.
local C, P = require("common"), require("places")
local xy, by, above, tagged, tag, area, place = C.xy, C.by, C.above, C.tagged, C.tag, C.area, C.place
local kept, note, offer = P.kept, P.note, P.offer
local M = { tagged = tagged, spot = P.spot, stretch = P.stretch, grab = P.grab, pull_line = P.pull, bar = require("titlebars").bar }

local steps = {
    left  = { up = "leftup", down = "leftdown", rightup = "leftup", rightdown = "leftdown", left = "wideleft", wideleft = "first" }, -- again: two thirds, one third, half
    right = { up = "rightup", down = "rightdown", leftup = "rightup", leftdown = "rightdown", right = "wideright", wideright = "last" },
    up    = { left = "leftup", right = "rightup", leftdown = "left", rightdown = "right", up = "all" },
    down  = { left = "leftdown", right = "rightdown", leftup = "left", rightup = "right", all = "back", down = "back" },
}
-- Hyprland maximizes one window on each workspace, and lets go of the one before. So here a window gets the whole
-- place, and `client` tells the app that it is maximized: it draws the right button, and can ask to go back.
local busy = false
local flying = {} -- by address: { way }, a new one for each flight, so that what belongs to an earlier one is left out
local function say(window, on)
    if tagged(window, "max") ~= on then tag(window, "max", on) end
    if window.fullscreen_client == (on and 1 or 0) and window.fullscreen == 0 then return end
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = on and 1 or 0, action = "set", window = by(window) }))
end
local moves, morph -- below
local function put(window, spot, monitor)
    local id, was = window.address, busy
    local k = kept[id]
    busy = true
    if spot == "back" then
        if k and k.spot then
            local a = area(window.monitor)
            -- Back to a place as large as the screen would look like nothing happened.
            if k.w > a.w * .95 and k.h > a.h * .95 then k.w, k.h = math.floor(a.w * .6), math.floor(a.h * .72); k.x, k.y = math.floor(a.x + (a.w - k.w) / 2), math.floor(a.y + (a.h - k.h) / 2) end
            local x, y, w, h = k.x, k.y, k.w, k.h
            morph(window, function(window) say(window, false); place(window, x, y, w, h) end)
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
        P.relax(id, spot, window.address)
        local x, y, w, h = M.spot(spot, m, id)
        morph(window, function(window) say(window, spot == "all"); place(window, x, y, w, h) end)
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

function M.fill(address)
    local window, to = hl.get_window("address:" .. address), P.offered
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
    if busy or flying[window.address] then return end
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
    if busy or not window or flying[window.address] or window.workspace and window.workspace.name == "special:minimized" or not window.floating or window.fullscreen ~= 0 then return end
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
    if not window.floating then return morph(window, function() hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized" })) end) end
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
local away = "special:minimized"
-- The shell shows it on the way into its icon in the dock, and out again (quickshell/desk/Flight.qml). The window itself
-- waits until its picture is there, but not for long: without the shell it just goes.
function moves() return (animation_options or {}).pace ~= 0 end
local function fly(way, window)
    local x, y = xy(window.at)
    local w, h = xy(window.size)
    hl.dispatch(hl.dsp.event(string.format("fly %s %s %.0f %.0f %.0f %.0f %.0f", way, window.address, x, y, w, h, above(window))))
end
-- While it carries this tag it can't be seen (rules.lua). Without an animation, or it would fade.
local function hide(address, on)
    local window = hl.get_window("address:" .. address)
    if not window then return end
    local function still(value) hl.dispatch(hl.dsp.window.set_prop({ prop = "no_anim", value = value, window = by(window) })) end
    if on then still("1") end
    tag(window, "flying", on)
    if not on then hl.timer(function() if hl.get_window("address:" .. address) then still("unset") end end, { timeout = 60, type = "oneshot" }) end
end
-- To another size: `change` does it as soon as the picture is there, and the old picture turns into the new one on the way.
-- Hyprland alone would leave what the app has drawn in a corner of the growing frame.
local function change(id, this)
    local window = hl.get_window("address:" .. id)
    if flying[id] ~= this or not window then return end
    hide(id, true)
    local was = busy
    busy = true
    this.change(window)
    busy = was
    this.way = "change"
    hl.timer(function()
        window = hl.get_window("address:" .. id)
        if window and flying[id] == this then fly("to", window) end
    end, { timeout = 1, type = "oneshot" })
    hl.timer(function() if flying[id] == this then M.landed(id) end end, { timeout = 1300, type = "oneshot" })
end
function morph(window, what)
    local id, now = window.address, flying[window.address]
    if not moves() or not window.workspace or not window.workspace.active or now and now.way ~= "change" then return what(window) end
    if now then now.change = what; return change(id, now) end
    local this = { way = "morph", change = what }
    flying[id] = this
    fly("morph", window)
    hl.timer(function() if flying[id] == this and this.way == "morph" then change(id, this) end end, { timeout = 160, type = "oneshot" })
end
function M.minimize(address)
    local window = address and hl.get_window("address:" .. address) or hl.get_active_window()
    if not window then return end
    local id, now = window.address, flying[window.address]
    if now and now.way == "out" then return end
    M.landed(id)
    if not moves() or not window.workspace or not window.workspace.active then return M.away(id) end
    local this = { way = "out" }
    flying[id] = this
    fly("out", window)
    hl.timer(function() if flying[id] == this then M.away(id) end end, { timeout = 180, type = "oneshot" })
end
-- The shell has its picture.
function M.ready(address)
    local f = flying[address]
    if not f then return end
    if f.way == "out" then M.away(address) elseif f.way == "morph" then change(address, f) end
end
function M.away(address)
    -- Hyprland takes "maximized" from a window that changes its workspace, and gives it back later. It keeps its place here.
    local this = { way = "gone" }
    flying[address] = this
    hl.timer(function() if flying[address] == this then flying[address] = nil end end, { timeout = 120, type = "oneshot" })
    local window = hl.get_window("address:" .. address)
    if not window then return end
    hl.dispatch(hl.dsp.window.set_prop({ prop = "no_anim", value = "1", window = by(window) })) -- its picture is on the way already
    hl.timer(function() if hl.get_window("address:" .. address) and (flying[address] == this or not flying[address]) then hl.dispatch(hl.dsp.window.set_prop({ prop = "no_anim", value = "unset", window = "address:" .. address })) end end, { timeout = 60, type = "oneshot" })
    -- One that is pinned is on every workspace, whatever it is moved to. Its tag stays, so it is pinned again later.
    if window.pinned then hl.dispatch(hl.dsp.window.pin({ action = "disable", window = by(window) })) end
    hl.dispatch(hl.dsp.window.move({ workspace = away, window = by(window), silent = true, follow = false }))
end
function M.back(address, space)
    space = space or hl.get_active_workspace()
    if not space then return end
    local at = "address:" .. address
    if moves() then hide(address, true) end
    hl.dispatch(hl.dsp.window.move({ workspace = space.id, window = at }))
    local window = hl.get_window(at)
    if window and tagged(window, "above") and not window.pinned then hl.dispatch(hl.dsp.window.pin({ action = "enable", window = at })) end
    hl.dispatch(hl.dsp.focus({ window = at }))
    if not moves() then return end
    -- It is in its place already, only not to be seen before its picture has landed there.
    local this = { way = "in" }
    flying[address] = this
    hl.timer(function()
        window = hl.get_window(at)
        if window and flying[address] == this then fly("in", window) end
    end, { timeout = 1, type = "oneshot" })
    hl.timer(function() if flying[address] == this then M.landed(address) end end, { timeout = 700, type = "oneshot" })
end
function M.landed(address)
    local f = flying[address]
    if f and (f.way == "in" or f.way == "change") then flying[address] = nil; hide(address, false) end
end
-- When something gives the focus to a minimized window, Hyprland shows that hidden workspace over everything, with all that
-- is in it, and it would stay there wherever you go. So it is closed at once. A window that asked for you comes back by
-- itself; when only the overview or the like has just let go of the keyboard, nobody asked.
hl.on("workspace.special_active", function(space, monitor)
    if not space or space.name ~= away or not monitor then return end
    local name, nobody = monitor.name, require("still").left()
    hl.timer(function()
        local m, window = hl.get_monitor(name), hl.get_active_window()
        if not m or not m.active_special_workspace or m.active_special_workspace.name ~= away then return end
        local asked = not nobody and window and window.workspace and window.workspace.name == away
        hl.dispatch(hl.dsp.workspace.toggle_special("minimized"))
        if asked then M.back(window.address, m.active_workspace) end
    end, { timeout = 1, type = "oneshot" })
end)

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

return M
