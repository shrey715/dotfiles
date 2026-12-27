-- Floating windows, the way an ordinary desktop has them: Super + arrows puts them in halves and quarters, they can
-- be maximized side by side, kept above or below the others, and they come back to the place they had.
local M = {}

-- By address: the place a window was put in (spot, and where that began), and its own place before that.
-- It is written down, because a reload of the settings starts this file again.
local kept = {}
local notes = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/windows-" .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "")
local function note()
    local out = io.open(notes, "w")
    if not out then return end
    for address, k in pairs(kept) do out:write(string.format("%s %s %d %d %d %d %d %d\n", address, k.spot or "-", k.at or 0, k.wide or 0, k.x, k.y, k.w, k.h)) end
    out:close()
end
local last = io.open(notes)
if last then
    for line in last:lines() do
        local address, spot, at, wide, x, y, w, h = line:match("^(%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+)$")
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

local halves = {
    left = { 0, 0, .5, 1 }, right = { .5, 0, .5, 1 }, up = { 0, 0, 1, .5 }, down = { 0, .5, 1, .5 }, all = { 0, 0, 1, 1 },
    leftup = { 0, 0, .5, .5 }, rightup = { .5, 0, .5, .5 }, leftdown = { 0, .5, .5, .5 }, rightdown = { .5, .5, .5, .5 },
}
-- From where it is, and the arrow, to where it goes. Not in here: the arrow's own half.
local steps = {
    left  = { up = "leftup", down = "leftdown", rightup = "leftup", rightdown = "leftdown" },
    right = { up = "rightup", down = "rightdown", leftup = "rightup", leftdown = "rightdown" },
    up    = { left = "leftup", right = "rightup", leftdown = "left", rightdown = "right", up = "all" },
    down  = { left = "leftdown", right = "rightdown", leftup = "left", rightup = "right", all = "back", down = "back" },
}
-- Where a place is on a monitor. Maximized is all of it, and the others keep the gaps of tiled windows.
function M.spot(spot, monitor)
    local a, s = area(monitor), halves[spot]
    if spot == "all" then return a.x, a.y, a.w, a.h end
    local gap = tonumber((hl.get_config("general.gaps_out") or {}).top) or 10
    local half = gap / 2 -- between two windows side by side
    a = { x = a.x + gap, y = a.y + gap, w = a.w - 2 * gap, h = a.h - 2 * gap }
    local px, py, pw, ph = a.x + a.w * s[1], a.y + a.h * s[2], a.w * s[3], a.h * s[4]
    if s[1] > 0 then px, pw = px + half, pw - half elseif s[3] < 1 then pw = pw - half end
    if s[2] > 0 then py, ph = py + half, ph - half elseif s[4] < 1 then ph = ph - half end
    return px, py, pw, ph
end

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
        local x, y, w, h = M.spot(spot, monitor or window.monitor)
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
function M.dropped(address, spot)
    local window = hl.get_window("address:" .. address)
    if not window then return end
    if spot then return put(window, spot, hl.get_monitor_at_cursor()) end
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
        put(window, steps[direction][where(window) or ""] or direction)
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
        for _, known in ipairs({ "^org%.gnome", "remmina", "quickshell", "jetbrains", "steam", "firefox", "^crx_", "portal%-gtk" }) do if name:find(known) then return true end end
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
