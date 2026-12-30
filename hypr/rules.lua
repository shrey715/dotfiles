-- The first workspaces are always there on the laptop, and the next ones on a monitor beside it.
local extra, count, names, layouts = {}, 4, {}, {}
local function always(first, monitor)
    local rules = {}
    for i = first, first + count - 1 do
        rules[#rules + 1] = hl.workspace_rule({ workspace = tostring(i), monitor = monitor, persistent = true, default = i == first, layout = layouts[tostring(i)] })
    end
    return rules
end
local function beside(monitor)
    if not monitor or monitor.name == "eDP-1" or extra[monitor.name] then return end
    extra[monitor.name] = always(count + 1, monitor.name)
end
function spaces(o)
    count, layouts = o.count or 4, o.layouts or {}
    for id, layout in pairs(layouts) do if tonumber(id) > count then hl.workspace_rule({ workspace = id, layout = layout }) end end
    always(1, "eDP-1")
    for _, monitor in ipairs(hl.get_monitors() or {}) do beside(monitor) end
    hl.config({ ["gestures.workspace_swipe_create_new"] = not o.fixed })
end
hl.on("monitor.added", beside)
hl.on("monitor.removed", function(monitor)
    -- Without this its empty workspaces would move to the laptop and stay.
    for _, rule in ipairs(extra[monitor and monitor.name] or {}) do rule:set_enabled(false) end
    if monitor then extra[monitor.name] = nil end
end)
-- One to the side of this one. With `around` the last is followed by the first.
function next_space(by, take)
    local here = hl.get_active_workspace()
    if not here or here.id < 1 then return end
    local to, o = here.id + by, space_options or {}
    if o.around or o.fixed then
        local first = here.id > count and here.id <= 2 * count and count + 1 or 1
        local last = first + count - 1
        if here.id <= last then
            if to > last then to = o.around and first or last elseif to < first then to = o.around and last or first end
        end
    end
    if to < 1 or to == here.id then return end
    hl.dispatch(take and hl.dsp.window.move({ workspace = to }) or hl.dsp.focus({ workspace = to }))
end

-- The laptop's screen can be off while another one is connected, but never the last one.
local own
local function laptop()
    if not laptop_screen_off then return end
    local others = 0
    for _, monitor in ipairs(hl.get_monitors() or {}) do if monitor.name ~= laptop_screen_off and monitor.name ~= "FALLBACK" then others = others + 1 end end
    if own ~= (others > 0) then
        own = others > 0
        if own then hl.monitor({ output = laptop_screen_off, disabled = true })
        else hl.monitor({ output = laptop_screen_off, disabled = false, mode = "preferred", position = "0x0", scale = 1 }) end
    end
end
hl.on("monitor.added", laptop)
hl.on("monitor.removed", laptop)
hl.on("hyprland.start", laptop)
hl.on("config.reloaded", laptop)

-- Settings, your commands and the system monitor.
hl.window_rule({ name = "commands", match = { class = "^org.quickshell$", title = "^(Commands|Settings|System monitor|Open file|Save file|Choose folder|Replace or skip)$" }, float = true, center = true })
-- How far copying is stays in the corner, and doesn't take the keyboard.
hl.window_rule({ name = "copying-files", match = { class = "^org.quickshell$", title = "^File operations$" }, float = true, no_initial_focus = true, move = { "monitor_w - window_w - 24", "monitor_h - window_h - 24" } })

-- A maximized floating window has straight corners, like the edges of the screen it touches.
hl.window_rule({ name = "maximized", match = { tag = "max" }, rounding = 0, border_size = 0, no_shadow = true })

-- Coming back from being minimized (windows.lua)
hl.window_rule({ name = "unseen", match = { tag = "unseen" }, opacity = "0 override 0 override 0 override" })
-- Thunar's small windows. Those without a parent would be tiled.
hl.window_rule({ name = "float-files-dialogs", match = { class = "^(thunar|Thunar)$", title = "^(Rename.*|Confirm.*|Bulk Rename.*|.* - Properties|Properties|Open With.*|Error|Warning|Question|Attention)$" }, float = true, center = true })
-- How a copy is going stays in the corner, out of the way of what Thunar asks about it.
hl.window_rule({ name = "copying", match = { class = "^(thunar|Thunar)$", title = "^File Operation Progress$" }, float = true, move = { "monitor_w - window_w - 24", "monitor_h - window_h - 24" } })
hl.window_rule({ name = "discord-setup", match = { title = "^Discord Setup$" }, float = true, center = true, size = { 360, 420 } })

-- Spotify paints a solid ground behind its page, so the glass has to come from here. Solid in full screen.
hl.window_rule({ name = "spotify-glass", match = { class = "^(spotify|Spotify)$" }, opacity = "0.82 0.82 1" })

-- Dragging out of an Xwayland app opens an invisible window that would take the focus.
hl.window_rule({
    name  = "xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Small tools and dialogs float in the middle.
hl.window_rule({
    name  = "float-tools",
    match = { class = "^(org.kde.kcalc|blueman-manager|org.kde.kdeconnect.*|xdg-desktop-portal-gtk|hyprland-share-picker)$" },
    float  = true,
    center = true,
})
-- The file windows apps draw themselves. Some don't say which app they belong to, and would be tiled. These are the titles
-- of Qt, GTK 3 and 4, Firefox, Chrome, VS Code, Java, Tk and zenity, in large and small letters.
local file_titles = {
    "open", "save", "save as", "save( a)? copy( as)?", "export( as)?", "import", "file upload", "find directory", "browse( for (files?|folders?))?",
    "(open|save|select|choose|pick|upload|import|export|load|attach|insert|add|find)( an?| the| one or more| multiple)?"
        .. " (files?|filename|folders?|director(y|ies)|file or folder|images?|pictures?|photos?|videos?|audio|media|documents?|project|archive|helper application)( as| to upload| to workspace)?",
}
hl.window_rule({
    name  = "float-file-windows",
    match = { title = "^(?i)(" .. table.concat(file_titles, "|") .. ")( ?(\\.\\.\\.|…|:))?$" },
    float  = true,
    center = true,
})
hl.window_rule({
    name  = "picture-in-picture",
    match = { title = "^Picture.in.[Pp]icture$" },
    float = true,
    pin   = true,
})

-- The windows of the dock and the notches grow for a card or a panel. What is in them moves by itself, and Hyprland
-- gliding to the new size would squeeze it for a moment.
hl.layer_rule({ name = "still", match = { namespace = "^(dock|notches|launcher|walls|leave|permit|switcher|window-menu)$" }, no_anim = true })
-- hyprpaper opens a new window for every picture. Hyprland would fade the old one out over the new, which has already come
-- through the dots of quickshell/desk/Dissolve.qml by then.
hl.layer_rule({ name = "wallpaper", match = { namespace = "^(hyprpaper|dissolve|marks)$" }, no_anim = true })
-- The tiles on the desktop are frosted glass, and only they: where the window is empty nothing is blurred. With `xray`
-- they show the wallpaper that Hyprland has blurred once, so a tile that moves costs nothing extra.
hl.layer_rule({ name = "glass", match = { namespace = "^desk$" }, blur = true, ignore_alpha = 0.3, xray = true })
