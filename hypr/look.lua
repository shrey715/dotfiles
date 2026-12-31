local theme = require("theme")

hl.config({
    general = {
        gaps_in  = 4,
        gaps_out = 10,
        float_gaps = 0, -- a maximized floating window reaches the edges
        border_size = 2,
        col = {
            active_border   = { colors = { theme.accent, theme.accent2 }, angle = 45 },
            inactive_border = theme.inactive,
        },
        resize_on_border = true,
        layout = "dwindle",
        snap = { enabled = true, window_gap = 12, monitor_gap = 12 }, -- floating windows stick to edges
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,
        shadow = { enabled = true, range = 12, render_power = 3, color = theme.shadow },
        dim_special = 0.55,
        blur   = { enabled = true, size = 6, passes = 2, vibrancy = 0.17 },
    },

    dwindle = { preserve_split = true },

    -- Windows as tabs in one place: pills above them, the open one white
    group = {
        col = { border_active = theme.accent, border_inactive = theme.inactive, border_locked_active = theme.accent, border_locked_inactive = theme.inactive },
        groupbar = {
            font_family = "Inter,Inter Variable,JetBrainsMono Nerd Font", font_size = 12, font_weight_active = "semibold", font_weight_inactive = "semibold",
            height = 28, indicator_height = 0, gradients = true, gradient_rounding = 10, gradient_round_only_edges = false,
            gaps_in = 5, gaps_out = 5, keep_upper_gap = true, middle_click_close = true,
            text_color = theme.background, text_color_inactive = theme.soft,
            col = { active = theme.accent, inactive = theme.raised, locked_active = theme.accent, locked_inactive = theme.raised },
        },
    },

    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        background_color         = theme.background,
        focus_on_activate        = true,
        allow_session_lock_restore = true, -- so hyprlock can take over if the lock screen crashes
        key_press_enables_dpms   = true,
        mouse_move_enables_dpms  = true,
    },

    cursor = {
        enable_hyprcursor = false, -- the same cursor files as every app
        sync_gsettings_theme = false, -- the Settings window does that
        inactive_timeout  = 5,     -- hide it after this many seconds
    },

    animations = { enabled = true },
})

hl.curve("out",    { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
-- For what leaves: "out" does nearly all of it at once, and a window that closes would be gone before it is seen to go.
hl.curve("leave",  { type = "bezier", points = { { 0.35, 0 }, { 0.45, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })

-- A spring that is there after about `time` seconds. A bounce of 0 never goes too far. Sent somewhere else on the way, a
-- window goes on with the speed it has. Hyprland has no speed for springs, so each pace needs one of its own.
local function spring(name, time, bounce)
    local w = 2 * math.pi / time
    hl.curve(name, { type = "spring", mass = 1, stiffness = w * w, dampening = 2 * (1 - bounce) * w })
end
-- How things move. A pace of 1 is the usual one, and 2 takes twice as long.
--   windows: popin, slide, gnomed or fade     spaces: slide, slidevert, slidefade or fade
--   off: the ones that don't move at all, by name
function animate(o)
    if o.pace == 0 then return hl.config({ ["animations.enabled"] = false }) end
    local all, open, space = o.pace or 1, o.window_pace or 1, o.space_pace or 1
    spring("open", .34 * all * open, .18)
    spring("move", .25 * all * open, 0)
    spring("space", .3 * all * space, 0)
    local function set(leaf, speed, how, style) hl.animation({ leaf = leaf, enabled = true, speed = speed * all, [(how == "out" or how == "leave") and "bezier" or "spring"] = how, style = style }) end
    local opens  = ({ popin = "popin 90%", slide = "slide", gnomed = "gnomed", fade = "popin 100%" })[o.open or "popin"]
    local closes = ({ popin = "popin 88%", slide = "slide", gnomed = "gnomed", fade = "popin 100%" })[o.close or "popin"]
    set("global",     4,           "out")
    set("border",     5,           "out")
    set("windows",    1,           "open")
    set("windowsMove", 3 * open,   "out")
    set("windowsIn",  1,           (o.open or "popin") == "popin" and "open" or "move", opens)
    set("windowsOut", 2.6 * open,  "leave", closes)
    set("fadeIn",     2 * open,    "out")
    set("fadeOut",    2.6 * open,  "leave")
    set("layers",     3,           "out", "fade")
    set("workspaces", 1,           "space", ({ slidefade = "slidefade 30%" })[o.spaces] or o.spaces or "slide")
    for name, leaves in pairs({ open = { "windowsIn", "fadeIn" }, close = { "windowsOut", "fadeOut" }, move = { "windowsMove" }, spaces = { "workspaces" } }) do
        if (o.off or {})[name] then for _, leaf in ipairs(leaves) do hl.animation({ leaf = leaf, enabled = false }) end end
    end
end
