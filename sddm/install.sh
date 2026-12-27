#!/bin/bash
# Installs the login screen: SDDM with this theme, drawn by Weston. Run it again after changing the theme,
# your wallpaper or your picture. The login screen can't read your home folder, so it gets copies.
#   ./sddm/install.sh          build and install, asks for your password
#   ./sddm/install.sh look     build it and show it in a window
# Undo: sudo rm /etc/sddm.conf.d/90-login-screen.conf
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
command -v weston sddm > /dev/null || { echo "Install sddm and weston first"; exit 1; }

build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
cp "$here"/{Main,Dots,Glyph}.qml "$here"/{metadata.desktop,theme.conf} "$build/"
[ -e ~/.config/wallpaper.jpg ] && convert ~/.config/wallpaper.jpg -resize 1920x1080^ -gravity center -extent 1920x1080 -blur 0x22 -brightness-contrast -10x0 -quality 90 "$build/background.jpg"
[ -e ~/.face ] && convert ~/.face -resize 512x512 "$build/face.png"
for weight in Regular SemiBold; do
    cp "$(fc-match -f '%{file}' "JetBrainsMono Nerd Font:style=$weight")" "$build/$weight.ttf"
done

if [ "${1:-}" = look ]; then
    weston --backend=wayland --shell=kiosk --width=1600 --height=900 --no-config --socket=login-look -- \
        env QT_QPA_PLATFORM=wayland QT_WAYLAND_SHELL_INTEGRATION=xdg-shell sddm-greeter-qt6 --test-mode --theme "$build"
    exit
fi
sudo install -d /usr/share/sddm/themes/dots /etc/sddm /etc/sddm.conf.d
sudo install -m 644 "$build"/* /usr/share/sddm/themes/dots/
sudo install -m 644 "$here/weston.ini" /etc/sddm/weston.ini
sudo install -m 644 "$here/90-login-screen.conf" /etc/sddm.conf.d/90-login-screen.conf
echo "Done. You will see it the next time you log out."
