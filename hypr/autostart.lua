-- hyprland-session.target starts the services that belong to a desktop:
-- hypridle, hyprpaper and hyprsunset. They stop with it on log out.
hl.on("hyprland.start", function()
    -- KDE Wallet, where Chrome keeps the key to its passwords. The login screen hands it your password,
    -- but it opens only once the desktop has told it that it is there. No [ ] here: Hyprland takes that for window rules.
    hl.exec_cmd("test -x /usr/share/libpam-kwallet-common/pam_kwallet_init && exec /usr/share/libpam-kwallet-common/pam_kwallet_init")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE HYPRLAND_INSTANCE_SIGNATURE"
        .. " XCURSOR_THEME XCURSOR_SIZE ELECTRON_OZONE_PLATFORM_HINT"
        .. "; systemctl --user daemon-reload; systemctl --user reset-failed; systemctl --user start hyprland-session.target; ~/.config/hypr/scripts/startup")
end)

hl.on("hyprland.shutdown", function()
    os.execute("for f in ~/.config/desktop/logout.d/*; do [ -x \"$f\" ] && [ -f \"$f\" ] && timeout 5 \"$f\"; done")
    os.execute("systemctl --user stop hyprland-session.target && sleep 0.1")
end)
