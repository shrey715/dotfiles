-- `hyprctl binds` lists every key with its description. How they are given out: Super and a letter opens or changes
-- something, and with Shift the same letter does what belongs to it (W windows and wallpapers, T this workspace and this
-- window, S to the scratchpad and into it). Arrows and numbers go somewhere, and take the window along with Shift.
local mod     = "SUPER"
local scripts = os.getenv("HOME") .. "/.config/hypr/scripts/"
local run     = hl.dsp.exec_cmd

local windows = require("windows")
local still = require("still")
local known, changed = pcall(require, "shortcuts") -- keys you changed in the Settings window, by their description
if not known or type(changed) ~= "table" then changed = {} end

local function bind(keys, action, description, options)
    options = options or {}
    options.description = description
    if description and changed[description] then keys = changed[description] end
    hl.bind(keys, action, options)
end

-- What changes a window, and what goes to a workspace. While something else fills the screen, they hold back (still.lua).
local function act(keys, action, description, options) bind(keys, still.guard(action), description, options) end
local function go(keys, action, description) bind(keys, still.guard(action, "go"), description) end

-- Super by itself opens the launcher: a short press, with nothing in between. Another key ends it without any help
-- (Hyprland then leaves out the release), but the mouse has to say so.
local alone, presses = false, 0
hl.bind(mod .. "_L", function()
    alone, presses = true, presses + 1
    local mine = presses
    hl.timer(function() if presses == mine then alone = false end end, { timeout = 350, type = "oneshot" })
end, { ignore_mods = true, non_consuming = true })
for _, button in ipairs({ "mouse:272", "mouse:273", "mouse:274", "mouse_up", "mouse_down" }) do
    hl.bind(mod .. " + " .. button, function() alone = false end, { non_consuming = true })
end
bind(mod .. " + " .. mod .. "_L", function() if alone and super_alone ~= false then hl.exec_cmd("qs ipc call notch toggle launcher") end end, "Launcher", { release = true })

-- Apps
bind(mod .. " + Q", run("kitty"), "Terminal")
bind(mod .. " + E", run("~/.local/bin/files"), "Files")
bind(mod .. " + B", run("gtk-launch google-chrome"), "Browser")
bind(mod .. " + Space", run("qs ipc call notch toggle launcher"), "Search")

-- Notches
bind(mod .. " + Tab", run("qs ipc call notch survey all"), "All workspaces")
bind(mod .. " + W", run("qs ipc call notch survey windows"), "Windows of this workspace")
bind(mod .. " + SHIFT + W", run("qs ipc call notch toggle walls"), "Wallpapers and presets")
bind(mod .. " + SHIFT + C", run("qs ipc call color pick"), "Color picker")
bind(mod .. " + N", run("qs ipc call notch toggle hub"), "Notification center")
bind(mod .. " + A", run("qs ipc call notch toggle control"), "Control panel")
bind(mod .. " + G", run("qs ipc call notch toggle board"), "Dashboard")
bind(mod .. " + V", run("qs ipc call notch toggle clips"), "Clipboard")
bind(mod .. " + period", run("qs ipc call notch toggle symbols"), "Emoji and symbols")
bind(mod .. " + X", run("qs ipc call commands toggle"), "Commands")
bind(mod .. " + I", run("qs ipc call settings toggle"), "Settings")
bind(mod .. " + slash", run("qs ipc call notch toggle keys"), "Keyboard shortcuts")
go(mod .. " + D", hl.dsp.focus({ workspace = "emptym" }), "Empty workspace")

-- Session
-- Settings decides what these do. Until you change it there, systemd handles them.
bind("switch:on:Lid Switch", run("qs ipc call power lid closed"), nil, { locked = true })
bind("switch:off:Lid Switch", run("qs ipc call power lid open"), nil, { locked = true })
bind("XF86PowerOff", run("qs ipc call power button"), nil, { locked = true })
bind(mod .. " + SHIFT + B", run("qs ipc call notch hide"), "Auto-hide top bar")
bind(mod .. " + L", run("systemctl --user start lockscreen.service"), "Lock")
bind("CTRL + ALT + Delete", run("qs ipc call session menu || " .. scripts .. "leave logout"), "Power menu")
bind("CTRL + SHIFT + Escape", run("qs ipc call monitor toggle || kitty --title \"System monitor\" btop"), "System monitor")

-- Windows
bind("ALT + F4", still.close, "Close window")
bind("ALT + F3", function() windows.menu() end, "Window menu")
bind(mod .. " + C", still.close, "Close window (alternative)")
act(mod .. " + CTRL + Escape", hl.dsp.window.kill(), "Force quit")
act(mod .. " + F", windows.fullscreen, "Fullscreen")
act(mod .. " + SHIFT + F", windows.maximize, "Maximize")
act(mod .. " + T", require("free"), "Toggle floating workspace")
act(mod .. " + SHIFT + T", windows.float, "Toggle floating")
act(mod .. " + H", function() windows.minimize() end, "Minimize")
act(mod .. " + SHIFT + H", windows.latest, "Restore minimized window")
act(mod .. " + P", windows.above, "Pin on top")
act(mod .. " + J", hl.dsp.layout("togglesplit"), "Toggle split direction")
-- quickshell/services/Recent.qml keeps the order and shows the windows while Alt is held.
bind("ALT + Tab", hl.dsp.global("desktop:next"), "Switch window")
bind("ALT + SHIFT + Tab", hl.dsp.global("desktop:previous"), "Switch window, reverse")
for _, alt in ipairs({ "Alt_L", "Alt_R" }) do
    hl.bind(alt, hl.dsp.global("desktop:choose"), { release = true, non_consuming = true, transparent = true, ignore_mods = true })
end
bind(mod .. " + mouse:272", hl.dsp.window.drag(), "Move window", { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), "Resize window", { mouse = true })

for _, direction in ipairs({ "left", "right", "up", "down" }) do
    -- A free window goes to that half, and with a second arrow to a quarter.
    act(mod .. " + " .. direction, windows.arrow(direction), "Focus " .. direction)
    act(mod .. " + SHIFT + " .. direction, hl.dsp.window.move({ direction = direction }), "Move window " .. direction)
end

-- Workspaces
for i = 1, 10 do
    local key = i % 10
    go(mod .. " + " .. key, hl.dsp.focus({ workspace = i }), "Workspace " .. i)
    act(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Move to workspace " .. i)
end
go(mod .. " + CTRL + right", function() next_space(1) end, "Next workspace")
go(mod .. " + CTRL + left", function() next_space(-1) end, "Previous workspace")
act(mod .. " + CTRL + SHIFT + right", function() next_space(1, true) end, "Move to next workspace")
act(mod .. " + CTRL + SHIFT + left", function() next_space(-1, true) end, "Move to previous workspace")
go(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), "Next active workspace")
go(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), "Previous active workspace")
-- Tabs: several windows in one place. New windows open as a tab while you are in one.
act(mod .. " + Y", hl.dsp.group.toggle(), "Tabs on or off")
act(mod .. " + ALT + right", hl.dsp.group.next(), "Next tab", { repeating = true })
act(mod .. " + ALT + left", hl.dsp.group.prev(), "Previous tab", { repeating = true })
for _, direction in ipairs({ "left", "right", "up", "down" }) do
    act(mod .. " + ALT + SHIFT + " .. direction, function()
        local window = hl.get_active_window()
        if not window then return end
        -- Out of the tabs it is in, or into those beside it
        if window.group then hl.dispatch(hl.dsp.window.move({ out_of_group = direction })) else hl.dispatch(hl.dsp.window.move({ into_group = direction })) end
    end, "Into or out of tabs " .. direction)
end

-- Apps with a hidden workspace of their own. A key brings the app over whatever you are doing, and hides it again.
-- Settings, Workspaces decides which apps, and Settings, Shortcuts changes the keys.
function hidden_apps(list)
    local keys = { "M", "U", "O" }
    for i, app in ipairs(list) do
        local space = "hidden-" .. app.id:gsub("[^%w]", "-")
        hl.workspace_rule({ workspace = "special:" .. space, gaps_out = { top = 74, bottom = 96, left = 200, right = 200 } })
        act(mod .. " + " .. (keys[i] or ("ALT + " .. i)), function()
            local empty = true
            for _, w in ipairs(hl.get_windows() or {}) do if w.workspace and w.workspace.name == "special:" .. space then empty = false end end
            -- First the workspace, then the app: it opens where you are.
            hl.dispatch(hl.dsp.workspace.toggle_special(space))
            if empty then hl.exec_cmd("systemd-run --user --scope --collect --quiet --slice=app.slice -- gtk-launch " .. app.id) end
        end, "Hidden " .. (app.name or app.id))
    end
end
go(mod .. " + S", hl.dsp.workspace.toggle_special("magic"), "Scratchpad")
act(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }), "Move to scratchpad")

-- Screenshots: saved in Pictures/Screenshots and copied
-- The first one freezes the screen. If the shell isn't running, the simple one takes over.
bind("Print", run("qs ipc call shot start || " .. scripts .. "screenshot area"), "Screenshot")
bind("CTRL + Print", run("qs ipc call shot video"), "Record screen")
bind("SHIFT + Print", run(scripts .. "screenshot screen"), "Screenshot, full screen")
bind(mod .. " + Print", run(scripts .. "screenshot window"), "Screenshot, window")

-- Sound, brightness and music. These also work while locked.
local held = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume", run("qs ipc call sound step 1 || wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), "Volume up", held)
bind("XF86AudioLowerVolume", run("qs ipc call sound step -1 || wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), "Volume down", held)
bind("XF86MonBrightnessUp", run("qs ipc call light screen 1 || " .. scripts .. "light screen up"), "Brightness up", held)
bind("XF86MonBrightnessDown", run("qs ipc call light screen -1 || " .. scripts .. "light screen down"), "Brightness down", held)
bind("XF86KbdBrightnessUp", run("qs ipc call light keys 1 || " .. scripts .. "light keys up"), "Keyboard light up", held)
bind("XF86KbdBrightnessDown", run("qs ipc call light keys -1 || " .. scripts .. "light keys down"), "Keyboard light down", held)
bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), "Mute", { locked = true })
bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), "Mute microphone", { locked = true })
bind("XF86AudioPlay", run("playerctl play-pause"), "Play or pause", { locked = true })
bind("XF86AudioPause", run("playerctl play-pause"), "Play or pause", { locked = true })
bind("XF86AudioNext", run("playerctl next"), "Next track", { locked = true })
bind("XF86AudioPrev", run("playerctl previous"), "Previous track", { locked = true })

-- A magnifying glass
local function zoom(by) return function() hl.config({ ["cursor.zoom_factor"] = by == 0 and 1 or math.max(1, math.min(8, (tonumber(hl.get_config("cursor.zoom_factor")) or 1) * by)) }) end end
bind(mod .. " + CTRL + equal", zoom(1.25), "Zoom in", { repeating = true })
bind(mod .. " + CTRL + minus", zoom(0.8), "Zoom out", { repeating = true })
bind(mod .. " + CTRL + 0", zoom(0), "Reset zoom")

-- Settings takes all keys for a moment while you press new ones.
hl.define_submap("catch", function() hl.bind("SUPER + CTRL + ALT + Escape", hl.dsp.submap("reset")) end)
