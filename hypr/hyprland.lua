-- Each part has its own file. Check changes with: Hyprland --verify-config
-- Hyprland reloads by itself when a file is saved.
-- Wiki for this version: https://wiki.hypr.land/0.56.0/

require("environment")
require("permissions")
require("monitors")
require("input")
require("look")
require("rules")
require("windows")
require("asking")
require("opening")
require("binds")
require("carry")
pcall(require, "settings") -- what you changed in the Settings window
pcall(require, "commands") -- keys of your own commands, written by the Commands window
require("after")
require("shake")
require("autostart")
