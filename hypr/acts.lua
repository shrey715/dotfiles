-- What a gesture or a mouse button can do. Settings names them.
local windows = require("windows")
local function ask(what) return function() hl.exec_cmd("qs ipc call " .. what) end end
return {
    overview   = ask("notch survey all"),
    windows    = ask("notch survey windows"),
    launcher   = ask("notch toggle launcher"),
    hub        = ask("notch toggle hub"),
    control    = ask("notch toggle control"),
    clips      = ask("notch toggle clips"),
    settings   = ask("settings toggle"),
    screenshot = ask("shot start"),
    lock       = function() hl.exec_cmd("systemctl --user start lockscreen.service") end,
    desktop    = function() hl.dispatch(hl.dsp.focus({ workspace = "emptym" })) end,
    next       = function() next_space(1) end,
    previous   = function() next_space(-1) end,
    maximize   = windows.maximize,
    minimize   = function() windows.minimize() end,
    fullscreen = windows.fullscreen,
    close      = function() hl.dispatch(hl.dsp.window.close()) end,
    free       = require("free"),
    play       = function() hl.exec_cmd("playerctl play-pause") end,
    song       = function() hl.exec_cmd("playerctl next") end,
    mute       = function() hl.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") end,
}
