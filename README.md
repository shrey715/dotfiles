# dotfiles

My Hyprland desktop: black, white and one red, with dot-matrix clocks, bars and icons.

![The desktop](screenshots/desktop.jpg)

| | |
| --- | --- |
| ![Windows and tabs](screenshots/windows.jpg) | ![Dashboard](screenshots/dashboard.jpg) |
| ![Launcher](screenshots/launcher.jpg) | ![Emoji and symbols](screenshots/emoji.jpg) |
| ![Control panel](screenshots/control.jpg) | ![Music, weather and calendar](screenshots/calendar.jpg) |
| ![Arranging the top bar](screenshots/arrange-bar.jpg) | ![Arranging the desktop](screenshots/arrange-desktop.jpg) |

- **Three notches** along the top that open into workspaces, music, notifications, a calendar and a control panel
- **Dock** with previews of windows, a menu for every app, pinning, and minimized windows
- **Dashboard** that grows out of the dock with Super + G: events, weather, what uses the computer, network and music
- **Tiles on the desktop** for the clock, weather, date, music, processor, memory, battery, events, storage, phone and a picture in dots
- **Arrange by dragging**: the pieces of the top bar, the tiles and the cards of the dashboard
- **Launcher** with Super by itself: a grid of all apps, and a search for apps, files, your own commands, sums, units, currencies and the web
- **Emoji, kaomoji and symbols** with Super + .
- **Clipboard history** with pictures
- **Overview** of every workspace with live windows, and Alt + Tab with pictures
- **Phone and tablet** through KDE Connect: battery, files, clipboard, ring
- **USB drives** open when you plug them in, and Eject tells you what still uses them
- **Settings** in one window: screens and their colors, sound, night light by the sun, keyboard, pointer, gestures, looks, title bars, the top bar and the dock, rules for apps, every shortcut, power on battery and plugged in, login and logout, privacy, backup and more
- **Calendar, timers, alarms and world clocks** behind the clock. Follow any calendar that has an iCal link. The launcher understands `timer 10 min tea`, `alarm 7:30` and `note buy milk`
- **System monitor** that adds up all processes of an app, and ends it
- **Encrypted folders** (gocryptfs), a firewall page (ufw), and a question before an app records the screen
- **Notes** on the desktop, and a menu with a right click
- **Game mode**, by itself for a game in full screen
- **Neovim** in the same look: completion, errors, debugging, several cursors and Claude Code. `remote.nvim`, a plugin made here, works on another computer over SSH the way VS Code does. With `npm install -g @github/copilot-language-server` and `:LspCopilotSignIn`, Copilot suggests code in gray and Tab takes it
- **A theme for VS Code**: the same black window, and a clear color for each part of the code and pixel icons for files. `vscode/make install` adds it
- **ZapFast** (WhatsApp) in the same colors. Choose Messages in its settings under Appearance: `zapfast/make` gives a copy of the program other colors for it, and the installed one stays as it is. `Dots` in the list of themes is the same without the round bubbles and floating buttons
- **Discord** as black glass, with a theme for BetterDiscord and a start script that keeps BetterDiscord in place when Discord updates
- **Spotify** in black, white and red, with covers made of dots that get their colors back under the pointer. A start script puts the [Spicetify](https://spicetify.app) theme back after an update
- **`updates`** in a terminal, for apt and Flatpak
- **A top bar and a dock that hide**, each in its own way on tiled and on floating workspaces. The edge of the screen brings them back
- **Floating or tiled**, for each workspace. Floating windows have title bars with buttons to close, maximize, minimize and keep above. Super + arrows puts them in halves and quarters, Super + Home keeps one above the others and Super + End below
- **Shake the pointer** and it grows, so you can find it
- **Tabs**: several windows in one place with Super + Y
- **Hidden workspaces** for apps that should be close but out of sight, such as Spotify on Super + M
- **Screenshots** of a frozen screen: an area, a window or all of it, with a timer, a magnifier that copies colors, and an editor to mark, cover and crop
- **Screen recording** of an area, a window or the screen, with sound
- **Notices** for the battery, keyboard layouts and Bluetooth, and a button for the sign-in page of a Wi-Fi network
- **Lock screen and login screen** that match. The lock screen comes back by itself if it ever crashes
- **Boot menu, startup and shutdown** in the same dots, for GRUB and Plymouth
- **Icons** of all your installed apps, redrawn as dots

`Super + /` lists every key.

## Install

Made on Ubuntu 26.10 with Hyprland 0.56 and Quickshell 0.3. Hyprland's config is Lua, so it needs 0.55 or newer.

You need: hyprland, quickshell, hyprpaper, hypridle, hyprlock, hyprsunset, kitty, thunar, starship, cava, grim, slurp, wl-clipboard, playerctl, jq, imagemagick, libnotify, cliphist, qalc, wf-recorder, kdeconnect, zenity, xdg-user-dirs, gocryptfs, qrencode, sound-theme-freedesktop, rustc, python3-dateutil, fd-find, uv, [Bibata](https://github.com/ful1e5/Bibata_Cursor) cursors (`bibata-cursor-theme`), and the JetBrainsMono Nerd Font.

```sh
git clone https://github.com/shrey715/dotfiles ~/.dotfiles && cd ~/.dotfiles
./install.sh
ln -s ~/Pictures/your-wallpaper.jpg ~/.config/wallpaper.jpg
./sddm/install.sh    # the login screen, if you use SDDM
```

Nothing is overwritten: what was there gets the ending `.before-dotfiles`.

Change these to fit your computer:

- `hypr/monitors.lua` and `hypr/rules.lua`: the laptop's screen is `eDP-1`
- `quickshell/services/Brightness.qml`: the backlight is `intel_backlight`
- `quickshell/services/Order.qml`: the apps in the dock

For title bars, install `hyprland-plugin-hyprbars`. With `hyprshutdown`, logging out and restarting ask every app to close first. For the brightness of monitors, `ddcutil`.

To use your own commands in a terminal, add this to `.zshrc`:

```sh
[ -r ~/.config/commands/commands.zsh ] && source ~/.config/commands/commands.zsh
```

### Boot menu and startup

For Ubuntu with GRUB and Plymouth. Keep copies of the two settings files first:

```sh
sudo cp /etc/default/grub /etc/default/grub.before-dots
sudo cp /etc/plymouth/plymouthd.conf /etc/plymouth/plymouthd.conf.before-dots
sudo cp -r boot/grub/dots /usr/share/grub/themes/
sudo cp -r boot/plymouth/dots /usr/share/plymouth/themes/
```

Set `GRUB_THEME="/usr/share/grub/themes/dots/theme.txt"` in `/etc/default/grub`, and `Theme=dots` under `[Daemon]` in `/etc/plymouth/plymouthd.conf`. Then:

```sh
sudo update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/dots/dots.plymouth 200
sudo update-grub
sudo update-initramfs -u -k "$(uname -r)"
```

To undo, put the two copies back, run `sudo update-alternatives --remove default.plymouth /usr/share/plymouth/themes/dots/dots.plymouth`, and then the last two commands again.

## Where things are

- `quickshell/`: the shell. `Theme.qml` has every color, size and font
- `hypr/`: Hyprland, the idle timer and the wallpaper
- `sddm/`: the login screen
- `vscode/`: the VS Code theme. `vscode/make` has its colors and writes the rest
- `zapfast/`: colors for ZapFast
- `discord/`: the BetterDiscord theme (`discord/make` writes it) and the start script. Install the .deb from [discord.com](https://discord.com/download) before `./install.sh`, and put [betterdiscord.asar](https://github.com/BetterDiscord/BetterDiscord/releases/latest) into `~/.config/BetterDiscord/data/`. The start script brings the theme along: from the second start on, it is in Discord's settings under Themes, as Dots
- `spicetify/`: the Spotify theme and its start script. Install Spotify and Spicetify, and run `sudo chmod a+wr /usr/share/spotify -R` before `./install.sh`
- `boot/`: the boot menu and the startup and shutdown animation. `boot/make` draws them
- `fonts/`: Inter for text and Doto for titles. With `Ndot 57` installed, titles use that instead
- `kitty/`, `starship/`, `gtk/`, `cava/`, `fastfetch/`, `btop/`: the rest
- `bin/`: `desk-ask` (Rust) finds apps, cursors and devices for the shell, `agenda` reads calendars, and `updates` updates the system from a terminal

After installing an app, run `~/.config/quickshell/icons/make` to redraw its icon. Problems show up in `journalctl --user -u quickshell -f`.

## Credits

- [Quickshell](https://quickshell.org) by outfoxxed, and [Hyprland](https://hypr.land)
- [quick-ricer](https://github.com/shrey715/quick-ricer), where the files in `quickshell/widgets` come from. MIT
- [Nothing](https://nothing.tech), whose dot-matrix look inspired this. None of its fonts or artwork are included
- [ChillPill-Shell](https://github.com/LUCKYS1NGHH/ChillPill-Shell), for the idea of a notch that opens up and the layout of the lock screen. None of its code is used
- [glyph-rice](https://github.com/Nebelung-cloud/glyph-rice), for the ideas of the tiles, the dashboard and the capture tools. None of its code is used
- [PixelArtIcons](https://pixelarticons.com) by Gerrit Halfmann, the file icons in the VS Code theme. MIT
- [Inter](https://rsms.me/inter) by Rasmus Andersson and [Doto](https://github.com/oliverlalan/Doto) by Óliver Lalan. SIL Open Font License
- [cava](https://github.com/karlstav/cava), which listens to the music

## License

[MIT](LICENSE). The icons in `vscode/icons` keep [their own](vscode/icons/LICENSE.txt), and so do the widgets in [`quickshell/widgets`](quickshell/widgets/LICENSE). Both are MIT, too. The fonts in `fonts/` have their licenses next to them.
