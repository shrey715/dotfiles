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
link thunar/uca.xml "$c/Thunar/uca.xml"
link thunar/helpers.rc "$c/xfce4/helpers.rc"
link thunar/xdg-terminals.list "$c/xdg-terminals.list"
link thunar/kitty.desktop "${XDG_DATA_HOME:-$HOME/.local/share}/xfce4/helpers/kitty.desktop"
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
link bin/desk-preview "$HOME/.local/bin/desk-preview"
link bin/desk-unpack "$HOME/.local/bin/desk-unpack"
link bin/desk-net "$HOME/.local/bin/desk-net"
link bin/desk-convert "$HOME/.local/bin/desk-convert"
link bin/desk-archive "$HOME/.local/bin/desk-archive"
# Space in Thunar shows a preview (thunar/uca.xml). Thunar writes this file when it ends, so close it first.
keys=$c/Thunar/accels.scm action='"<Actions>/ThunarActions/uca-action-1798265893143831-5"'
mkdir -p "$c/Thunar" && touch "$keys"
grep -qF "(gtk_accel_path $action \"space\")" "$keys" || { sed -i "\#uca-action-1798265893143831-5#d" "$keys"; echo "(gtk_accel_path $action \"space\")" >> "$keys"; }
# AppImages, which no app opens by itself: xdg-open would give them to the browser
apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
mkdir -p "$apps"
printf '[Desktop Entry]\nType=Application\nName=AppImage\nNoDisplay=true\nExec=%s %%f\nMimeType=application/vnd.appimage;application/x-iso9660-appimage;\n' "$HOME/.local/bin/open-file" > "$apps/appimage.desktop"
update-desktop-database -q "$apps" 2>/dev/null || true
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
# Thunar: the location bar as buttons, line icons in the sidebar, and rows with room
for setting in "last-location-bar string ThunarLocationButtons" "misc-symbolic-icons-in-sidepane bool true" "misc-small-toolbar-icons bool true" "shortcuts-icon-size string THUNAR_ICON_SIZE_16" \
    "tree-icon-size string THUNAR_ICON_SIZE_16" "last-details-view-zoom-level string THUNAR_ZOOM_LEVEL_50_PERCENT" "last-compact-view-zoom-level string THUNAR_ZOOM_LEVEL_50_PERCENT" "last-separator-position int 208"; do
    set -- $setting; xfconf-query -c thunar -p "/$1" -n -t "$2" -s "$3" 2> /dev/null || true
done
[ -e "$HOME/.face" ] && "$here/fastfetch/logo"
# Settings and the dock need these, so without rustc this stops here.
mkdir -p "$HOME/.local/bin"
for tool in desk-ask desk-jobs desk-fm; do
    [ "$HOME/.local/bin/$tool" -nt "$here/bin/$tool.rs" ] || rustc --edition 2024 -O -C panic=abort -C strip=symbols -C overflow-checks=on "$here/bin/$tool.rs" -o "$HOME/.local/bin/$tool"
done
echo "Done. Log out and into Hyprland. For the login screen: ./sddm/install.sh."
