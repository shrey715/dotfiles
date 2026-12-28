-- Title bars, from the package hyprland-plugin-hyprbars: how they look, and which apps get one.
local B = {}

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
        for _, known in ipairs({ "^org%.gnome", "remmina", "quickshell", "jetbrains", "steam", "firefox", "^crx_" }) do if name:find(known) then return true end end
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
    function B.bar()
        local window = hl.get_active_window()
        if not window or window.class == "" then return end
        local has = titlebars(window) > 0 -- it has ours now, so take it away
        know(window.class, has)
        write(yours, window.class, has)
    end
end

return B
