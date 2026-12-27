-- See what is connected: hyprctl monitors all
hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "0x0", scale = 1 })

-- Anything else goes to the right of what is there, at a size that suits it.
hl.monitor({ output = "", mode = "preferred", position = "auto-right", scale = "auto" })
