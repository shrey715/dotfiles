-- Who may see the screen without asking. It counts once "Ask before an app records the screen" is on in Settings:
-- then every other program that tries gets a question first. Hyprland reads these when it starts.
for _, program in ipairs({
    "/usr/(bin|local/bin)/quickshell",                             -- the overview, Alt + Tab and the dock
    "/usr/(bin|local/bin)/grim",                                   -- screenshots
    "/usr/(bin|local/bin)/wf-recorder",                            -- videos, which only you start
    "/usr/(bin|local/bin)/hyprpicker",                             -- the color picker
    "/usr/(bin|local/bin)/hyprlock",
    "/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland",        -- video calls. It asks you which screen itself.
}) do
    hl.permission({ binary = program, type = "screencopy", mode = "allow" })
end
hl.permission({ binary = "/usr/lib/x86_64-linux-gnu/hyprland/plugins/libhyprbars\\.so", type = "plugin", mode = "allow" }) -- title bars
