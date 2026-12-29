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
-- Closes what is in front: the thing that fills the screen, or the window.
function S.close()
    if now == "leave" then hl.exec_cmd("qs ipc call notch close") elseif not now then hl.dispatch(hl.dsp.window.close()) end
end

return S
