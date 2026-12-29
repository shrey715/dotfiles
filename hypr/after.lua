-- Last: what needs to know your settings first. Each of these has its standard in its own file.
local acts, still = require("acts"), require("still")
if dress_bars then dress_bars(bar_options or {}) end
spaces(space_options or {})
animate(animation_options or {})
hidden_apps(hidden_options or { { id = "spotify", name = "Spotify" } })

-- Gestures: what each does, by fingers and direction. `move` follows the fingers from one workspace to the next, and the
-- overview follows them too.
local kinds = { desktop = "go", next = "go", previous = "go" }
for _, name in ipairs({ "overview", "windows", "launcher", "hub", "control", "clips", "settings", "play", "song", "mute", "lock" }) do kinds[name] = "free" end
local swipes = { ["3 side"] = "move", ["3 up"] = "overview", ["3 down"] = "windows" }
for key, act in pairs(gesture_options or {}) do swipes[key] = act end
for key, act in pairs(swipes) do
    local fingers, way = key:match("^(%d) (%w+)$")
    local direction = way == "side" and "horizontal" or way
    if act == "move" then still.swipe(tonumber(fingers), direction)
    elseif act == "overview" or act == "windows" then hl.gesture({ fingers = tonumber(fingers), direction = direction, action = still.pull(act) })
    elseif acts[act] then hl.gesture({ fingers = tonumber(fingers), direction = direction, action = still.guard(acts[act], kinds[act]) }) end
end
-- The buttons at the side of a mouse. Without a job they are back and forward, as apps know them.
for button, act in pairs(button_options or {}) do
    if acts[act] then hl.bind("mouse:" .. button, still.guard(acts[act], kinds[act])) end
end
-- Push to talk: the microphone is on while this key is held.
if talk_key then
    hl.bind(talk_key, function() hl.exec_cmd("qs ipc call sound talk true") end, { ignore_mods = true, non_consuming = true })
    hl.bind(talk_key, function() hl.exec_cmd("qs ipc call sound talk false") end, { ignore_mods = true, non_consuming = true, release = true, transparent = true })
end
require("edges")
