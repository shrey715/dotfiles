-- While something fills the screen, the workspace behind it holds still. Otherwise a swipe or a key would change what you
-- can't see. Some of these you can leave by going to a workspace: they close first. The others have to be ended.
local S = {}
local modes = {
    overview = "leave", walls = "leave", launcher = "leave", leave = "leave", ["window-menu"] = "leave",
    arrange = "stay", screenshot = "stay", ["screenshot-editor"] = "stay", backdrop = "stay", permit = "stay", switcher = "stay",
}
local now, locked = nil, false

-- The swipe from one workspace to the next belongs to Hyprland, so it is taken away for as long as that takes.
local swipes = {}
local function set(on)
    for _, g in ipairs(swipes) do
        if g.on ~= on then
            g.on = on
            hl.gesture({ fingers = g.fingers, direction = g.direction, action = on and "workspace" or "unset" })
        end
    end
end
local function look()
    now = locked and "stay" or nil
    for _, layer in ipairs(select(2, pcall(hl.get_layers)) or {}) do
        local how = modes[layer.namespace]
        -- One that was closed stays in the list, only not mapped any more.
        if layer.mapped and (how == "stay" or how and not now) then now = how end
    end
    set(now == nil)
end
local function soon() hl.timer(look, { timeout = 1, type = "oneshot" }) end
hl.on("layer.opened", soon)
hl.on("layer.closed", soon)
-- One of them is open, or was a moment ago: it takes the focus along, and Hyprland gives it to some window then.
local ended = 0
hl.on("layer.closed", function(layer)
    if not layer or not modes[layer.namespace] then return end
    ended = ended + 1
    hl.timer(function() ended = ended - 1 end, { timeout = 400, type = "oneshot" })
end)
function S.left() return now ~= nil or ended > 0 end

function S.swipe(fingers, direction)
    swipes[#swipes + 1] = { fingers = fingers, direction = direction, on = false }
    look()
end
-- The lock screen isn't a layer. systemd/lockscreen.service says when it comes and goes.
function S.lock(on) locked = on; look() end

-- What a key or a gesture does now. `go` is for what takes you to another workspace: it leaves what is open first. `free`
-- opens something else of the shell in its place. Anything else would happen to a window you can't see, so it waits.
function S.guard(action, kind)
    local function run() if type(action) == "function" then action() else hl.dispatch(action) end end
    return function()
        if not now or now == "leave" and kind == "free" then return run() end
        if now ~= "leave" or kind ~= "go" then return end
        -- It holds the keyboard, and gives it back to the window from before. So first that, and then this.
        hl.exec_cmd("qs ipc call notch close")
        hl.timer(run, { timeout = 170, type = "oneshot" })
    end
end
-- The overview, pulled open or shut. The shell hears where the fingers are, and how fast they were when they let go.
function S.pull(what)
    local on, gone, seen = false, 0, {}
    local function say(...) hl.dispatch(hl.dsp.event("pull " .. string.format(...))) end
    return {
        start = function(e)
            on, gone, seen = now ~= "stay", 0, { { e.time_ms, 0 } }
            if on then say("from %s %s", what, e.direction) end
        end,
        update = function(e)
            if not on then return end
            local d = ({ UP = -e.delta.y, DOWN = e.delta.y, LEFT = -e.delta.x, RIGHT = e.delta.x })[e.direction] or 0
            gone = gone + d
            seen[#seen + 1] = { e.time_ms, gone }
            say("to %.1f", gone)
        end,
        ["end"] = function(e)
            if not on then return end
            on = false
            -- Over the last 150 ms before the fingers were gone, as GNOME does. Lifting them takes some of that.
            while #seen > 1 and e.time_ms - seen[2][1] > 150 do table.remove(seen, 1) end
            local a, b = seen[1], seen[#seen]
            say("end %.0f", e.time_ms - b[1] > 150 and 0 or (b[2] - a[2]) / math.max(16, b[1] - a[1]) * 1000)
        end,
    }
end
-- To another workspace without the way there: the overview goes into it by itself.
function S.hop(to)
    hl.animation({ leaf = "workspaces", enabled = false, speed = 1, bezier = "out" })
    hl.dispatch(to)
    hl.timer(function() animate(animation_options or {}) end, { timeout = 90, type = "oneshot" })
end
-- Closes what is in front: the thing that fills the screen, or the window.
function S.close()
    if now == "leave" then hl.exec_cmd("qs ipc call notch close") elseif not now then hl.dispatch(hl.dsp.window.close()) end
end

return S
