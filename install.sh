#!/bin/bash
# Links these dotfiles into your home folder. What was there before is kept next to it, ending in .before-dotfiles
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

link() { # what, where
    mkdir -p "$(dirname "$2")"
    [ "$(readlink -f "$2" 2>/dev/null)" = "$here/$1" ] && return
    if [ -e "$2" ] || [ -L "$2" ]; then mv -T --backup=numbered "$2" "$2.before-dotfiles"; fi
    ln -s "$here/$1" "$2"
    echo "$2"
}
c=${XDG_CONFIG_HOME:-$HOME/.config}
link quickshell "$c/quickshell"
link hypr "$c/hypr"
link kitty "$c/kitty"
link nvim "$c/nvim"
link gtk/gtk.css "$c/gtk-3.0/gtk.css"
link gtk/gtk.css "$c/gtk-4.0/gtk.css"
link gtk/colors.css "$c/gtk-3.0/colors.css"
link gtk/colors.css "$c/gtk-4.0/colors.css"
link gtk/settings.ini "$c/gtk-3.0/settings.ini"
link gtk/settings.ini "$c/gtk-4.0/settings.ini"
link kitty/xdg-terminals.list "$c/xdg-terminals.list"
if [ -x /usr/bin/zapfast ]; then
    link zapfast/Dots.json "$c/zapfast/themes/Dots.json"
    link zapfast/zapfast "$HOME/.local/bin/zapfast"
    apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
    mkdir -p "$apps"
    sed "s#^Exec=zapfast#Exec=$HOME/.local/bin/zapfast#" /usr/share/applications/zapfast.desktop > "$apps/zapfast.desktop"
fi
if [ -e /usr/share/discord/discord.desktop ]; then
    link discord/discord "$HOME/.local/bin/discord"
    apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
    mkdir -p "$apps"
    sed "s#/usr/bin/discord#$HOME/.local/bin/discord#" /usr/share/discord/discord.desktop > "$apps/discord.desktop"
fi
if [ -e /usr/share/applications/org.kde.kcalc.desktop ]; then
    link kcalc/kcalc "$HOME/.local/bin/kcalc"
    apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
    mkdir -p "$apps"
    sed "s#^Exec=kcalc#Exec=$HOME/.local/bin/kcalc#" /usr/share/applications/org.kde.kcalc.desktop > "$apps/org.kde.kcalc.desktop"
fi
spice=$(command -v spicetify || echo "$HOME/.spicetify/spicetify")
if [ -e /usr/share/spotify/spotify.desktop ] && [ -x "$spice" ]; then
    link spicetify/Dots "$c/spicetify/Themes/Dots"
    link spicetify/spotify "$HOME/.local/bin/spotify"
    apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
    mkdir -p "$apps"
    sed "s#^Exec=spotify#Exec=$HOME/.local/bin/spotify#" /usr/share/spotify/spotify.desktop > "$apps/spotify.desktop"
    "$spice" config current_theme Dots color_scheme Dots inject_css 1 replace_colors 1 > /dev/null
fi
# Plasma Integration tells the dock about downloads. Ubuntu's package sets it up for Chromium and Firefox, but not for Google Chrome.
helper=/usr/share/plasma-browser-integration/org.kde.plasma.browser_integration.json
if [ -e "$helper" ] && [ -d "$c/google-chrome" ]; then
    mkdir -p "$c/google-chrome/NativeMessagingHosts"
    ln -sfn "$helper" "$c/google-chrome/NativeMessagingHosts/"
fi
for font in Inter Doto; do link fonts/$font.ttf "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/$font.ttf"; done
link bin/updates "$HOME/.local/bin/updates"
link bin/agenda "$HOME/.local/bin/agenda"
link bin/desk-update "$HOME/.local/bin/desk-update"
link bin/open-file "$HOME/.local/bin/open-file"
link bin/files "$HOME/.local/bin/files"
link bin/desk-preview "$HOME/.local/bin/desk-preview"
link bin/desk-unpack "$HOME/.local/bin/desk-unpack"
link bin/desk-net "$HOME/.local/bin/desk-net"
link bin/desk-convert "$HOME/.local/bin/desk-convert"
link bin/desk-archive "$HOME/.local/bin/desk-archive"
# AppImages, which no app opens by itself: xdg-open would give them to the browser
apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
mkdir -p "$apps"
printf '[Desktop Entry]\nType=Application\nName=App store\nGenericName=Software\nKeywords=install;software;flathub;flatpak;apt;package;\nCategories=System;PackageManager;\nIcon=system-software-install\nExec=qs ipc call store open\n' > "$apps/store.desktop"
# The other windows of this shell, so the launcher and the dock know them as apps (quickshell/services/Apps.qml)
own() { printf '[Desktop Entry]\nType=Application\nName=%s\nKeywords=%s\nCategories=System;\nIcon=%s\nExec=qs ipc call %s\n' "$2" "$3" "$4" "$5" > "$apps/$1.desktop"; }
own desk-settings Settings "preferences;options;control;" preferences-system 'settings open ""'
own desk-monitor "System monitor" "task manager;processes;kill;end;processor;memory;temperature;" utilities-system-monitor "monitor open"
own desk-commands Commands "alias;shortcut;script;" preferences-desktop-keyboard-shortcuts "commands open"
printf '[Desktop Entry]\nType=Application\nName=Install\nNoDisplay=true\nExec=%s %%f\nMimeType=application/vnd.debian.binary-package;application/x-deb;application/vnd.flatpak;application/vnd.flatpak.ref;\n' "$HOME/.local/bin/open-file" > "$apps/install-file.desktop"
printf '[Desktop Entry]\nType=Application\nName=AppImage\nNoDisplay=true\nExec=%s %%f\nMimeType=application/vnd.appimage;application/x-iso9660-appimage;\n' "$HOME/.local/bin/open-file" > "$apps/appimage.desktop"
# The file manager, for folders and for archives if you choose it (quickshell/files). Programs that show a file in its folder ask bin/desk-jobs.rs.
link quickshell/icons/desk-files.svg "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/desk-files.svg"
printf '[Desktop Entry]\nType=Application\nName=Files\nGenericName=File manager\nKeywords=folder;explorer;thunar;dolphin;\nCategories=System;FileManager;Utility;\nIcon=desk-files\nExec=%s %%U\nMimeType=inode/directory;application/zip;application/x-7z-compressed;application/x-tar;application/x-compressed-tar;application/x-xz-compressed-tar;application/x-zstd-compressed-tar;application/x-bzip2-compressed-tar;application/vnd.rar;application/vnd.ms-cab-compressed;\nActions=new;\n\n[Desktop Action new]\nName=New window\nExec=qs ipc call files window ""\n' "$HOME/.local/bin/files" > "$apps/files.desktop"
update-desktop-database -q "$apps" 2>/dev/null || true
xdg-mime default files.desktop inode/directory 2>/dev/null || true
xdg-mime default install-file.desktop application/vnd.debian.binary-package application/x-deb application/vnd.flatpak application/vnd.flatpak.ref 2>/dev/null || true
xdg-mime default appimage.desktop application/vnd.appimage application/x-iso9660-appimage 2>/dev/null || true
link cava/config "$c/cava/config"
link fastfetch/config.jsonc "$c/fastfetch/config.jsonc"
link btop/dots.theme "$c/btop/themes/dots.theme"
link starship/starship.toml "$c/starship.toml"
link portal/hyprland-portals.conf "$c/xdg-desktop-portal/hyprland-portals.conf"
# The window to open and save files, for every app (quickshell/files). D-Bus starts it when one is asked for.
link bin/desk-files "$HOME/.local/bin/desk-files"
data=${XDG_DATA_HOME:-$HOME/.local/share}
link portal/dots.portal "$data/xdg-desktop-portal/portals/dots.portal"
mkdir -p "$data/dbus-1/services"
printf '[D-BUS Service]\nName=org.freedesktop.impl.portal.desktop.dots\nExec=%s\n' "$HOME/.local/bin/desk-files" > "$data/dbus-1/services/org.freedesktop.impl.portal.desktop.dots.service"
link systemd/hyprland-session.target "$c/systemd/user/hyprland-session.target"
link systemd/quickshell.service "$c/systemd/user/quickshell.service"
link systemd/clipboard@.service "$c/systemd/user/clipboard@.service"
link systemd/kdeconnect.service "$c/systemd/user/kdeconnect.service"
link systemd/lockscreen.service "$c/systemd/user/lockscreen.service"

mkdir -p "$c/commands" "$c/desktop"
chmod 700 "$c/commands" "$c/desktop"
touch "$c/desktop/gtk-colors.css" "$c/desktop/kitty-colors.conf"
[ -e "$c/commands/commands.json" ] || cp "$here/commands.example.json" "$c/commands/commands.json"
[ -e "$c/desktop/idle.conf" ] || touch "$c/desktop/idle.conf"
[ -e "$c/hypr/hyprsunset.conf" ] || printf 'profile {\n    time = 6:30\n    identity = true\n}\n\nprofile {\n    time = 19:00\n    temperature = 5000\n}\n' > "$c/hypr/hyprsunset.conf"
[ -e "$c/desktop/wallpaper.jpg" ] || ln -sfn ../wallpaper.jpg "$c/desktop/wallpaper.jpg" # the shell links one of the right size
[ -e "$c/wallpaper.jpg" ] || echo "Next: link a picture to $c/wallpaper.jpg"
[ -e "$HOME/.face" ] || echo "Next: put your picture at ~/.face"
systemctl --user daemon-reload
systemctl --user enable quickshell.service clipboard@text.service clipboard@image.service kdeconnect.service 2>/dev/null
# The shell asks for passwords itself (quickshell/services/Permit.qml). Only one program can.
systemctl --user mask --now hyprpolkitagent.service 2>/dev/null || true
"$here/quickshell/icons/make"
for setting in "cursor-theme Bibata-Modern-Ice" "cursor-size 24" "icon-theme Dots"; do gsettings set org.gnome.desktop.interface $setting; done
"$here/theme/apply"
[ -e "$HOME/.face" ] && "$here/fastfetch/logo"
# Settings and the dock need these, so without rustc this stops here.
mkdir -p "$HOME/.local/bin"
for tool in desk-ask desk-jobs desk-fm desk-store; do
    [ "$HOME/.local/bin/$tool" -nt "$here/bin/$tool.rs" ] || rustc --edition 2024 -O -C panic=abort -C strip=symbols -C overflow-checks=on "$here/bin/$tool.rs" -o "$HOME/.local/bin/$tool"
done
echo "Done. Log out and into Hyprland. For the login screen: ./sddm/install.sh."
