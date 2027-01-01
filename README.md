# dotfiles

My Hyprland setup on Ubuntu. Black, white, one red, and dots everywhere.

![The desktop, with widgets, the bar and the dock](screenshots/desktop.webp)

The bar, dock, launcher, widgets, settings and lock screen are one shell, written in QML for [Quickshell](https://quickshell.org). The apps around it have themes to match.

![The launcher, the player and calendar, the dashboard, and changing presets](screenshots/clip.webp)

[Presets](#presets) · [What's in it](#whats-in-it) · [Keys](#keys) · [Install](#install) · [Good to know](#good-to-know) · [Credits](#credits)

## Presets

A preset changes the colors, corners, outlines, numbers, widgets and wallpaper together. Six come with it, and you can save your own. You choose which parts to take from presets, so one can change the colors and leave your widgets where they are.

The colors can also come from the wallpaper: eight sets of background, text and accent, made so that the text stays readable. They can follow it when it changes.

| Dots | Paper |
| --- | --- |
| ![Dots](screenshots/desktop.webp) | ![Paper](screenshots/preset-paper.webp) |
| **Survey** | **Halftone** |
| ![Survey](screenshots/preset-survey.webp) | ![Halftone](screenshots/preset-halftone.webp) |
| **Amber** | **Mist** |
| ![Amber](screenshots/preset-amber.webp) | ![Mist](screenshots/preset-mist.webp) |

## What's in it

**The bar and what opens from it.** Three notches: workspaces, media and the clock, and the status icons. What's playing is in there with its buttons. Both the bar and the dock can hide.

| Player, lyrics, calendar | Control panel |
| --- | --- |
| ![Player with lyrics, weather, calendar and events](screenshots/hub.webp) | ![Control panel](screenshots/control.webp) |

- Notifications with a history of 24 hours, clipboard history, emoji, a color picker, and a do not disturb that ends by itself
- Colored dots while an app uses your camera (green), microphone (orange), screen (violet) or location (blue)
- A file shelf in the middle notch: drop files on it, drag them out again later, or drop them on your phone to send them
- Your phone through KDE Connect

**Launcher, dashboard and dock.** The launcher finds apps, files and single settings, does maths and units, searches the web and runs your own commands. Drag one app onto another to make a folder.

| Launcher | Dashboard |
| --- | --- |
| ![Launcher](screenshots/launcher.webp) | ![Dashboard](screenshots/dashboard.webp) |
| **Downloads in the dock** | **All workspaces** |
| ![A download with its progress in the dock's menu](screenshots/download.webp) | ![Overview of all workspaces](screenshots/overview.webp) |

- The dock counts notifications and shows how far browser downloads are. You can cancel them there and, in Chrome, pause them.
- Drag an app out of the dock to where its window should open.

**Windows and files.** Workspaces tile or float, each as you like. Everything moves on springs you can interrupt, and snapped windows resize together.

| Tiled windows | Space shows a file without opening it |
| --- | --- |
| ![Windows](screenshots/windows.webp) | ![Preview of a photo](screenshots/preview.webp) |
| **One file window for every app** | |
| ![The window to open files](screenshots/files.webp) | The box at the top searches and takes paths. The preview knows pictures, videos, music, PDFs, code, Markdown, archives, folders and fonts. |

**Files.** A file manager of its own, in Rust and QML, with the things I missed from Dolphin and none of KDE's libraries. The windows to open and save files in other apps are made of the same parts.

- Tabs, two folders side by side, folders that fold out in the list, group headings, real folder sizes, and a panel with details
- Archives open like folders, and other computers over SSH are in the sidebar
- Undo for copying, moving, renaming and the trash. What is there already is asked about with both pictures side by side
- Convert and shrink pictures, videos and music, rename many files at once, and do single things as administrator
- When saving, a click on another file takes its name, and one button brings the suggested one back

**App store.** Apps from Flathub and Ubuntu in one list, searched on your computer. A `.deb`, a Flatpak or an AppImage shows what it is before anything of it runs. New versions of AppImages are only kept when their checksum is right.

**Making it yours.** Drag widgets, bar pieces and dashboard cards where you want them. Panels, buttons, lists and pictures can each be as round or as square as you like, and presets remember it. The settings app covers nearly everything, so you rarely have to open a config file.

| Settings | Arranging the desktop |
| --- | --- |
| ![Settings, with the presets](screenshots/settings.webp) | ![Arranging the desktop](screenshots/arrange.webp) |

**And also**

- Screenshots and screen recording, with an editor that can blur, number, put a light on one part and add a frame
- Screen time, sticky notes, a system monitor and encrypted folders
- Lock screen, login screen, boot menu and shutdown screen that all match
- Every app icon redrawn in dots
- Themes for Neovim, VS Code, Discord, Spotify, ZapFast (WhatsApp), kitty, KCalc and btop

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
| Super + E | Files. Space there shows a preview |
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
<summary>More about presets and quotes</summary>

They are in Settings under Presets, and in the gallery (Super + Shift + W, then Tab). Change anything about one, such as its widgets, and you can save that, or save it as a new one. Yours are kept in `~/.config/desktop/looks.json`. A preset looks for its wallpaper by name in the folder your current one is in, and keeps yours if it isn't there.

You can also edit that file by hand, and what you save shows at once.

**Your own widgets.** A right click on a widget has Edit QML. It makes a copy in `~/.config/desktop/widgets`, opens it, and shows every change as you save it. A mistake is shown in the widget, with its line. Settings, Widgets makes new ones, and also drawings for the wallpaper, which are in `~/.config/desktop/overlays`. They are programs like the rest of the shell, so only use files you trust.

The quote widget needs a free key from [API Ninjas](https://api-ninjas.com). Paste it in Settings, under Widgets.

</details>

<details>
<summary>Packages</summary>

hyprland, quickshell, hyprpaper, hypridle, hyprlock, hyprsunset, hyprpicker, kitty, starship, cava, grim, slurp, wl-clipboard, playerctl, jq, imagemagick, bubblewrap, sshfs, tumbler, ffmpeg, flatpak, fonts-ibm-plex, libnotify, cliphist, qalc, wf-recorder, kdeconnect, python3-gi, xdg-user-dirs, gocryptfs, qrencode, sound-theme-freedesktop, rustc, python3-dateutil, fd-find, uv, poppler-utils, 7zip, bat, qml6-module-qtmultimedia, [Bibata](https://github.com/ful1e5/Bibata_Cursor) cursors (`bibata-cursor-theme`) and the JetBrainsMono Nerd Font.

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
<summary>Downloads and media from the browser</summary>

Plasma Integration tells the dock how far your downloads are, and gives browser media its cover and length. It doesn't need Plasma:

```sh
sudo apt install plasma-browser-integration
./install.sh
```

Then add it to [Chrome](https://chromewebstore.google.com/detail/plasma-integration/cimiefiiaegbelhefglklhhakcgmhkai) or [Firefox](https://addons.mozilla.org/firefox/addon/plasma-integration/). Without it, the dock only shows that something is downloaded.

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

- Your own scripts can run when the preset, wallpaper, colors, power or network change, and when you lock or unlock: Settings, Startup & session.
- In power saver there is no blur or shadow, and the music bars are slower. Settings, Power turns that off.
- Colors, sizes and fonts are in `quickshell/Theme.qml`.
- A newly installed app gets its dotted icon by itself. `~/.config/quickshell/icons/make` draws all of them again. Settings, Colors has the icons in color or in one color too.
- Wallpapers are shown from a copy of just the size of your screen, in `~/.cache/desktop/wallpapers`. It uses less memory, and it is how you choose the part that shows.
- Rain and snow on the wallpaper are off by default. They cost 6 to 8% of one processor core while the desktop is visible, and stop on battery, behind windows, and when nobody is there.
- Archives and AppImages are read in a sandbox, without network and without access to your files.
- Files deletes for good only after asking. Everything else can be undone, also after a restart.
- A mistake in `~/.config/desktop/settings.json` doesn't lose anything: the last working settings are used until you fix it.
- `updates` in a terminal updates apt and Flatpak together.
- Titles use Doto. If you have `Ndot 57` installed, they use that.
- The file window is `bin/desk-files`. To get GTK's back, take the `FileChooser` line out of `portal/hyprland-portals.conf`.
- `sudo ~/.dotfiles/bin/sleep-test`, unplugged and with your work saved, finds out which kind of sleep uses less battery and keeps it.
- The location dot knows GeoClue. Chrome looks up where you are by itself, so it can't be seen there.
- If something breaks, look at `journalctl --user -u quickshell -f`.

## Credits

Ideas and methods:

- [Nothing](https://nothing.tech) for the dot-matrix look, the lights around the notch and the colored privacy dots. None of its fonts or artwork are in here.
- [ChillPill-Shell](https://github.com/LUCKYS1NGHH/ChillPill-Shell) for the idea of a notch that opens up, and the layout of the lock screen
- [glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) for the ideas behind the tiles, the dashboard and the capture tools
- [Caelestia](https://github.com/caelestia-dots/shell), [end-4's dots-hyprland](https://github.com/end-4/dots-hyprland), [Noctalia](https://github.com/noctalia-dev/noctalia-shell) and [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell), whose feature lists helped me decide what to build
- [KDE Plasma](https://kde.org/plasma-desktop/) for much of what the settings app covers, and with [Tiling Assistant](https://github.com/Leleat/Tiling-Assistant) by Leleat for snapped windows that resize together
- [Dolphin](https://apps.kde.org/dolphin/) and [KIO](https://invent.kde.org/frameworks/kio) by the KDE community, whose features and care with files the file manager is measured by. None of their code is used.
- Apple's talk [Designing Fluid Interfaces](https://developer.apple.com/videos/play/wwdc2018/803/) for springs you can interrupt and throw, and Quick Look on the Mac for the preview
- [fluid-interfaces](https://github.com/nathangitter/fluid-interfaces) by Nathan Gitter, where I learned how those gestures are calculated
- [Invisible Details of Interaction Design](https://rauno.me/craft/interaction-design) by Rauno Freiberg and [Nielsen Norman Group on animation](https://www.nngroup.com/articles/animation-duration/) for what should not be animated, and for closing faster than opening
- The [Hyprland wiki](https://wiki.hypr.land/configuring/code-snippets/) and [this discussion](https://github.com/hyprwm/Hyprland/discussions/8281) for minimizing into a hidden workspace
- [digit](https://github.com/altugcetin/digit) by altugcetin for the ideas of the file shelf, dragging apps out of the dock, the drawn choices in Settings, scripts on events, color sets from the wallpaper, icon styles, app folders, rain and snow, the spotlight and frames for screenshots, the folders with pictures in them, the app store and the sheet before an app is installed, how settings are laid out, and several details of how things move and save power. None of its code is used.
- [remote-nvim.nvim](https://github.com/amitds1997/remote-nvim.nvim) by amitds1997 for the idea behind the Neovim plugin for SSH

Software, pictures and data:

- [Quickshell](https://quickshell.org) by outfoxxed, and [Hyprland](https://hypr.land) with its [title bars](https://github.com/hyprwm/hyprland-plugins)
- [Plasma Integration](https://invent.kde.org/plasma/plasma-browser-integration) by Kai Uwe Broulik and David Edmundson, which tells the dock about browser downloads
- [quick-ricer](https://github.com/shrey715/quick-ricer), my other project. The files in `quickshell/widgets` come from there.
- [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) for icons that have no dotted version, and [Bibata](https://github.com/ful1e5/Bibata_Cursor) for the pointers
- [PixelArtIcons](https://pixelarticons.com) by Gerrit Halfmann, used in the VS Code theme (MIT)
- [Inter](https://rsms.me/inter) by Rasmus Andersson and [Doto](https://github.com/oliverlalan/Doto) by Óliver Lalan (SIL Open Font License)
- [cava](https://github.com/karlstav/cava) for the music bars, [LRCLIB](https://lrclib.net) for lyrics, [Open-Meteo](https://open-meteo.com) for the weather and [API Ninjas](https://api-ninjas.com) for quotes
- [BetterDiscord](https://github.com/BetterDiscord/BetterDiscord), [Spicetify](https://spicetify.app) and [ZapFast](https://github.com/crmne/zapfast) by Carmine Paolino, which the app themes are for

## License

[MIT](LICENSE). The [icons](vscode/icons/LICENSE.txt), the [widgets](quickshell/widgets/LICENSE) and the fonts in `fonts/` come with their own licenses.
