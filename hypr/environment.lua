local theme = require("theme")

hl.env("XCURSOR_THEME", theme.cursor)
hl.env("XCURSOR_SIZE", theme.cursorSize)

-- Electron apps such as VS Code and Claude: draw on Wayland, not through Xwayland.
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Qt apps take their icons and font from the GTK settings.
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
