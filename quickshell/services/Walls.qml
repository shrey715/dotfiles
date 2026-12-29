pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs

// The wallpaper by itself: a new one every so often, or another one at night. And a small message for workspaces.
Singleton {
    id: root
    property var all: []
    readonly property bool dark: { const [f, t, n] = [Night.hours.from, Night.hours.to, Qt.formatTime(clock.date, "HH:mm")]; return f > t ? n >= f || n < t : n >= f && n < t; }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    function start(): void { refresh(); }

    function next(): void { look.running = true; }

    // ---- the pictures in the folder

    property var files: []
    property string folder: ""
    function refresh(): void { see.running = true; }
    Process { id: see; command: [Prefs.ask, "wallpapers"]; stdout: StdioCollector { onStreamFinished: { try { const said = JSON.parse(text); root.files = said.all; root.folder = said.folder; } catch (e) {} } } }
    // Asks for pictures and copies them there. `then` gets the first one.
    property var then: null
    function add(done: var): void { then = done; ask.running = true; }
    Process {
        id: ask
        command: ["sh", "-c", `
            picked=$(zenity --file-selection --multiple --separator='
' --title="Add wallpapers" --filename="$HOME/Pictures/" --file-filter="Pictures | *.jpg *.jpeg *.png *.webp") || exit 1
            mkdir -p "$1"; first=
            while IFS= read -r f; do
                [ -f "$f" ] || continue
                name=\${f##*/}; to="$1/$name"; n=1
                if [ "$(dirname "$f")" != "$1" ]; then
                    while [ -e "$to" ] && ! cmp -s "$f" "$to"; do n=$((n + 1)); to="$1/\${name%.*}-$n.\${name##*.}"; done
                    [ -e "$to" ] || cp -- "$f" "$to" || continue
                fi
                [ -n "$first" ] || { first=$to; printf '%s' "$to"; }
            done <<EOF
$picked
EOF
        `, "add", root.folder || Quickshell.env("HOME") + "/Pictures"]
        stdout: StdioCollector { id: added }
        onExited: code => { root.refresh(); const f = added.text.trim(); if (root.then) root.then(f); root.then = null; }
    }
    // To the trash. The one that hangs is replaced first.
    function drop(file: string): void {
        const rest = files.filter(f => f !== file);
        if (!file || !rest.length) return;
        if (file === Paper.now) Paper.hang(rest[Math.min(rest.length - 1, files.indexOf(file))]);
        files = rest;
        Quickshell.execDetached(["gio", "trash", "--", file]);
    }

    // ---- how light it is behind the large clock, which is written on the wallpaper itself

    property real light: 0
    // Light or dark, whichever can be read there, unless you chose one.
    readonly property color ink: {
        const [light_, dark] = Theme.light ? [Theme.ground, Theme.ink] : [Theme.ink, Theme.ground];
        if (Prefs.now.heroInk !== "auto") return Prefs.now.heroInk === "dark" ? dark : light_;
        const far = c => Math.abs(c.r * 0.3 + c.g * 0.59 + c.b * 0.11 - light);
        return Prefs.now.marks === "print" || far(Theme.ink) >= far(Theme.ground) ? Theme.ink : Theme.ground;
    }
    Process {
        id: shade
        readonly property var spot: Tiles.list.find(t => t.kind === "hero") ?? { x: 0, y: 0, w: 4, h: 1 }
        function part(n: int, of: int, length: int): int { return Math.round(n / of * length); }
        command: ["convert", Paper.now + "[0]", "-resize", "160x90^", "-gravity", "center", "-extent", "160x90", "+gravity",
            "-crop", `${part(spot.w, Tiles.columns, 160)}x${part(spot.h, Tiles.rows, 90)}+${part(spot.x, Tiles.columns, 160)}+${part(spot.y, Tiles.rows, 90)}`, "+repage", "-colorspace", "gray", "-format", "%[fx:mean]", "info:"]
        stdout: StdioCollector { onStreamFinished: root.light = Number(text) || 0 }
    }
    Timer { id: settle; interval: 120; onTriggered: if (shade.running) restart(); else shade.running = true }
    readonly property string about: Paper.now + JSON.stringify(shade.spot)
    onAboutChanged: if (Paper.now) settle.restart()

    // ---- the most colorful ones in the wallpaper, made light enough to read on black

    property var colors: []
    property bool follow: false
    function sample(): void { if (Paper.now && !hues.running) hues.running = true; }
    Process {
        id: hues
        command: ["sh", "-c", `convert "$1[0]" -resize 120x120 -modulate 100,140 +dither -colors 24 -unique-colors txt:- | grep -oE '#[0-9A-Fa-f]{6}'`, "find", Paper.now]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = text.trim().split("\n").filter(Boolean).map(h => Qt.color(h)).filter(c => c.hsvSaturation > 0.35 && c.hsvValue > 0.2);
                const out = [];
                for (const c of all.sort((a, b) => b.hsvSaturation * b.hsvValue - a.hsvSaturation * a.hsvValue))
                    if (!out.some(o => Math.min(Math.abs(o.hsvHue - c.hsvHue), 1 - Math.abs(o.hsvHue - c.hsvHue)) < 0.06)) out.push(Qt.hsva(c.hsvHue, Math.min(0.78, c.hsvSaturation), 0.95, 1));
                root.colors = out.slice(0, 6).map(c => String(c));
                if (root.follow && Prefs.now.tintFollows) Prefs.set("tint", root.colors[0] ?? Prefs.now.ink);
                root.follow = false;
            }
        }
    }
    Connections { target: Paper; function onHung(): void { root.colors = []; if (Prefs.now.tintFollows) root.follow = true; root.sample(); } }
    Process {
        id: look
        command: [Prefs.ask, "wallpapers"]
        stdout: StdioCollector {
            onStreamFinished: {
                let said;
                try { said = JSON.parse(text); } catch (e) { return; }
                const list = said.all.filter(f => f !== said.now);
                if (!list.length) return;
                const at = said.all.indexOf(said.now);
                Paper.hang(Prefs.now.wallMix ? list[Math.floor(Math.random() * list.length)] : said.all[(at + 1) % said.all.length]);
            }
        }
    }
    Timer { interval: Math.max(1, Prefs.now.wallEvery) * 60000; repeat: true; running: Prefs.now.wallMode === "slides"; onTriggered: root.next() }

    // At night the other picture is shown, but the link still points to yours of the day.
    readonly property string shown: Prefs.now.wallMode === "day" && dark && Prefs.now.wallNight ? Prefs.now.wallNight : ""
    readonly property bool special: shown !== "" || Object.keys(Prefs.now.wallScreens).length > 0
    onShownChanged: soon.restart()
    Connections { target: Prefs; function onNowChanged(): void { if (root.mine !== JSON.stringify(Prefs.now.wallScreens)) soon.restart(); } }
    Connections { target: Paper; function onNowChanged(): void { if (root.special) soon.restart(); } }
    Connections { target: Quickshell; function onScreensChanged(): void { if (root.special) soon.restart(); } }
    property string mine: JSON.stringify(Prefs.standard.wallScreens)
    Timer { id: soon; interval: 700; onTriggered: { root.mine = JSON.stringify(Prefs.now.wallScreens); if (Paper.now) Paper.spread(root.shown || Paper.now); } }

    readonly property string space: Hyprland.focusedWorkspace?.name ?? ""
    onSpaceChanged: if (Prefs.now.spaceSay && Ui.settled && space && !space.startsWith("special")) Ui.show({ kind: "words", icon: Icons.grid, text: Prefs.now.spaceNames[space] || "Workspace " + space }, 900)
}
