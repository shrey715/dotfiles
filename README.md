# dotfiles

My Hyprland setup on Ubuntu. Black, white, one red, and dots everywhere.

![The desktop](screenshots/desktop.jpg)

| | |
| --- | --- |
| ![Windows and tabs](screenshots/windows.jpg) | ![Dashboard](screenshots/dashboard.jpg) |
| ![Launcher](screenshots/launcher.jpg) | ![Emoji and symbols](screenshots/emoji.jpg) |
| ![Control panel](screenshots/control.jpg) | ![Music, weather and calendar](screenshots/calendar.jpg) |
| ![Arranging the top bar](screenshots/arrange-bar.jpg) | ![Arranging the desktop](screenshots/arrange-desktop.jpg) |

## What's in it

- A top bar split into three notches and a dock, both of which can hide
- A launcher for apps, files, maths, units, web searches and your own commands
- Tiling or floating windows, set per workspace. Snapped windows resize together
- Movement on springs that you can interrupt, and an overview that follows three fingers
- One window to open and save files in every app, with search and paths in the same box
- Presets that change what the whole interface is made of, and a wallpaper gallery
- Desktop widgets anywhere on the screen, each with its own colors (right click), and a bar and dashboard that you rearrange by dragging
- A settings app, so you rarely have to open a config file
- Notifications, calendar, timers, clipboard history, an emoji picker, a color picker
- Lyrics, screen time, and a do not disturb that ends by itself
- Screenshots and screen recording, with an editor
- Your phone through KDE Connect
- Lock screen, login screen, boot menu and shutdown screen that all match
- Every app icon redrawn in dots

Neovim, VS Code, Discord, Spotify, ZapFast (WhatsApp), kitty, Thunar and btop have themes to go with it.

## Keys

| Key | |
| --- | --- |
| Super | Launcher |
| Super + Q | Terminal |
| Super + Tab | All workspaces (or swipe up with three fingers). Type to find a window |
| Super + W | Windows on this workspace (or swipe down) |
| Super + Shift + W | Wallpapers and presets |
| Super + Shift + C | Color picker |
| Super + arrows | Snap a floating window |
| Super + T | Switch the workspace between tiling and floating |
| Super + Y | Stack windows as tabs |
| Super + G | Dashboard |
| Super + A | Control panel |
| Super + N | Notifications and calendar |
| Super + V | Clipboard history |
| Super + . | Emoji |
| Super + M | Spotify, on its own hidden workspace |
| Super + Shift + B | Hide the bar |
| Super + I | Settings |
| Super + / | Everything else |

## Install

I run this on Ubuntu 26.10 with Hyprland 0.56 and Quickshell 0.3. The Hyprland config is written in Lua, so you need 0.55 or newer.

```sh
git clone https://github.com/shrey715/dotfiles ~/.dotfiles && cd ~/.dotfiles
./install.sh
ln -s ~/Pictures/your-wallpaper.jpg ~/.config/wallpaper.jpg
./sddm/install.sh    # the login screen, if you use SDDM
```

Your old configs are kept, with `.before-dotfiles` added to their names.

<details>
<summary>Presets</summary>

Super + Shift + W, then Tab: Dots, Survey, Paper, Halftone, Amber and Mist. Change anything about one, such as its widgets, and you can save that, or save it as a new one. Yours are kept in `~/.config/desktop/looks.json`. A preset looks for its wallpaper by name in the folder your current one is in, and keeps yours if it isn't there.

The quote widget needs a free key from [API Ninjas](https://api-ninjas.com). Paste it in Settings, under Widgets.

</details>

<details>
<summary>Packages</summary>

hyprland, quickshell, hyprpaper, hypridle, hyprlock, hyprsunset, hyprpicker, kitty, thunar, starship, cava, grim, slurp, wl-clipboard, playerctl, jq, imagemagick, libnotify, cliphist, qalc, wf-recorder, kdeconnect, python3-gi, xdg-user-dirs, gocryptfs, qrencode, sound-theme-freedesktop, rustc, python3-dateutil, fd-find, uv, [Bibata](https://github.com/ful1e5/Bibata_Cursor) cursors (`bibata-cursor-theme`) and the JetBrainsMono Nerd Font.

Optional: `hyprland-plugin-hyprbars` for title bars, `hyprshutdown` so apps get asked before a logout or restart, `ddcutil` for the brightness of external monitors.

</details>

<details>
<summary>Things to change for your machine</summary>

- `hypr/monitors.lua` and `hypr/rules.lua`: my laptop screen is `eDP-1`
- `quickshell/services/Brightness.qml`: my backlight is `intel_backlight`
- `quickshell/services/Order.qml`: the apps in the dock

For your own commands (Super + X) in the terminal, add this to `.zshrc`:

```sh
[ -r ~/.config/commands/commands.zsh ] && source ~/.config/commands/commands.zsh
```

</details>

<details>
<summary>App themes</summary>

Install the app first, then run `./install.sh`.

- Discord: get the .deb from [discord.com](https://discord.com/download) and put [betterdiscord.asar](https://github.com/BetterDiscord/BetterDiscord/releases/latest) into `~/.config/BetterDiscord/data/`. After the second start, turn on Dots under Themes in the settings.
- Spotify: needs [Spicetify](https://spicetify.app) and `sudo chmod a+wr /usr/share/spotify -R`.
- ZapFast: choose Messages under Appearance.
- VS Code: `vscode/make install`
- Neovim: for Copilot, run `npm install -g @github/copilot-language-server`, then `:LspCopilotSignIn`. There's also a small plugin, `remote.nvim`, for working over SSH.

Discord and Spotify drop their themes when they update. The start scripts here put them back.

</details>

<details>
<summary>Boot menu and startup screen (GRUB and Plymouth)</summary>

Back up the two config files first:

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

To undo it, restore the two backups, run `sudo update-alternatives --remove default.plymouth /usr/share/plymouth/themes/dots/dots.plymouth`, then the last two commands again.

</details>

## Good to know

- Colors, sizes and fonts are in `quickshell/Theme.qml`.
- Installed a new app? Run `~/.config/quickshell/icons/make` to give it a dotted icon.
- `updates` in a terminal updates apt and Flatpak together.
- Titles use Doto. If you have `Ndot 57` installed, they use that.
- The file window is `bin/desk-files`. To get GTK's back, take the `FileChooser` line out of `portal/hyprland-portals.conf`.
- If something breaks, look at `journalctl --user -u quickshell -f`.

## Credits

- [Quickshell](https://quickshell.org) by outfoxxed, and [Hyprland](https://hypr.land)
- [quick-ricer](https://github.com/shrey715/quick-ricer), my other project. The files in `quickshell/widgets` come from there.
- [Nothing](https://nothing.tech) for the dot-matrix look. None of its fonts or artwork are in here.
- [ChillPill-Shell](https://github.com/LUCKYS1NGHH/ChillPill-Shell) for the idea of a notch that opens up, and the layout of the lock screen
- [glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) for the ideas behind the tiles, the dashboard and the capture tools
- [PixelArtIcons](https://pixelarticons.com) by Gerrit Halfmann, used in the VS Code theme (MIT)
- [Inter](https://rsms.me/inter) by Rasmus Andersson and [Doto](https://github.com/oliverlalan/Doto) by Óliver Lalan (SIL Open Font License)
- [cava](https://github.com/karlstav/cava) for the music bars

## License

[MIT](LICENSE). The [icons](vscode/icons/LICENSE.txt), the [widgets](quickshell/widgets/LICENSE) and the fonts in `fonts/` come with their own licenses.
