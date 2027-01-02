pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The wallpaper that hangs now. It is a link, so that everything that shows it can use one name. On the screen is a copy of it
// that is just as large as that screen, with the part you chose (bin/wall-fit): a photo has many more pixels than that, and
// hyprpaper and the graphics card would keep them all.
Singleton {
    id: root
    property string now: ""
    readonly property string fitted: ready[Quickshell.screens[0]?.name ?? ""] ?? now      // as it is on the first screen
    property var ready: ({})         // by screen
    Process { running: true; command: ["readlink", "-f", Prefs.home + "/.config/wallpaper.jpg"]; stdout: StdioCollector { onStreamFinished: { root.now = text.trim(); if (root.now) root.look(); } } }
    // `keep`: what chose it brings its own colors, so they aren't taken from the picture even if they follow it.
    property bool keeps: false
    function hang(path: string, keep: bool): void {
        keeps = keep;
        now = path;
        hung();
        Quickshell.execDetached(["sh", "-c", 'ln -sfn "$1" ~/.config/wallpaper.jpg', "hang", path]);
        spread(path);
    }
    // On every screen, except the ones with a picture of their own. desk/Dissolve.qml shows it first, through dots or at
    // once, and has it hung then: hyprpaper leaves a gap between two pictures.
    readonly property bool dots: Prefs.now.wallFade && Prefs.now.pace > 0 && !Game.on
    function spread(path: string): void { fit(Quickshell.screens.map(s => ({ name: s.name, file: Prefs.now.wallScreens[s.name] || path })), true); }
    signal hung
    signal turned(monitor: string, file: string)
    // hyprpaper may still be starting.
    function wait(monitor: string, file: string): void { Quickshell.execDetached(["sh", "-c", 'for i in 1 2 3 4 5 6; do hyprctl hyprpaper wallpaper "$1,$2,cover" 2>&1 | grep -qi "^ok" && exit; sleep 1; done', "wait", monitor, file]); }
    function show(monitor: string, file: string): void { Quickshell.execDetached(["hyprctl", "hyprpaper", "wallpaper", `${monitor},${file},cover`]); }

    // ---- the part that is shown: { x, y, zoom } by picture. Without one it is the middle.

    function part(file: string): var { return Object.assign({ x: 0.5, y: 0.5, zoom: 1 }, Prefs.now.wallCrops[file] ?? {}); }
    function crop(file: string, to: var): void {
        const next = Object.assign({}, Prefs.now.wallCrops), p = Object.assign(part(file), to);
        if (p.zoom === 1 && p.x === 0.5 && p.y === 0.5) delete next[file]; else next[file] = p;
        Prefs.set("wallCrops", next);
        spread(now);
    }
    // At the start the one for the first screen hangs already (hypr/hyprpaper.conf). The other screens get theirs, also when one is
    // connected later.
    Connections { target: Quickshell; function onScreensChanged(): void { if (root.now) soon.restart(); } }
    Timer { id: soon; interval: 900; onTriggered: root.look() }
    function look(): void { fit(Quickshell.screens.map(s => ({ name: s.name, file: Prefs.now.wallScreens[s.name] || now })), false); }
    property var next: null          // what came while the last one was made
    function fit(list: var, turn: bool): void {
        if (work.running) { next = { list, turn }; return; }
        work.list = list;
        work.turn = turn;
        work.command = ["sh", "-c", 'while [ $# -gt 0 ]; do "$0" "$1" "$2" "$3" "$4" "$5" "$6"; shift 6; done', Quickshell.shellPath("../bin/wall-fit"),
            ...[].concat(...list.map(l => { const s = Quickshell.screens.find(q => q.name === l.name), p = part(l.file), k = s?.devicePixelRatio ?? 1; return [Math.round((s?.width ?? 1920) * k), Math.round((s?.height ?? 1080) * k), p.x, p.y, p.zoom, l.file].map(String); }))];
        work.running = true;
    }
    Process {
        id: work
        property var list: []
        property bool turn: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.next) return;
                const made = text.split("\n"), all = {};
                work.list.forEach((l, i) => { if (made[i]) { all[l.name] = made[i]; if (work.turn) root.turned(l.name, made[i]); else if (i > 0) root.wait(l.name, made[i]); } });
                root.ready = Object.assign({}, root.ready, all);
                // hyprpaper and the lock screen begin with this one (hypr/hyprpaper.conf).
                if (root.fitted) Quickshell.execDetached(["sh", "-c", 'ln -sfn "$1" ~/.config/desktop/wallpaper.jpg', "fitted", root.fitted]);
            }
        }
        onExited: if (root.next) { const n = root.next; root.next = null; Qt.callLater(root.fit, n.list, n.turn); }
    }
}
