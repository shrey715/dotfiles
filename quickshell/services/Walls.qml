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
    readonly property bool dark: { const [f, t, n] = [Prefs.hours.from, Prefs.hours.to, Qt.formatTime(clock.date, "HH:mm")]; return f > t ? n >= f || n < t : n >= f && n < t; }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    function start(): void {}

    function next(): void { look.running = true; }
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
                Prefs.hang(Prefs.now.wallMix ? list[Math.floor(Math.random() * list.length)] : said.all[(at + 1) % said.all.length]);
            }
        }
    }
    Timer { interval: Math.max(1, Prefs.now.wallEvery) * 60000; repeat: true; running: Prefs.now.wallMode === "slides"; onTriggered: root.next() }

    // At night the other picture is shown, but the link still points to yours of the day.
    readonly property string shown: Prefs.now.wallMode === "day" && dark && Prefs.now.wallNight ? Prefs.now.wallNight : ""
    readonly property bool special: shown !== "" || Object.keys(Prefs.now.wallScreens).length > 0
    onShownChanged: soon.restart()
    Connections { target: Prefs; function onNowChanged(): void { if (root.mine !== JSON.stringify(Prefs.now.wallScreens)) soon.restart(); } function onWallpaperChanged(): void { if (root.special) soon.restart(); } }
    Connections { target: Quickshell; function onScreensChanged(): void { if (root.special) soon.restart(); } }
    property string mine: JSON.stringify(Prefs.standard.wallScreens)
    Timer { id: soon; interval: 700; onTriggered: { root.mine = JSON.stringify(Prefs.now.wallScreens); if (Prefs.wallpaper) Prefs.paper(root.shown || Prefs.wallpaper); } }

    readonly property string space: Hyprland.focusedWorkspace?.name ?? ""
    onSpaceChanged: if (Prefs.now.spaceSay && Ui.settled && space && !space.startsWith("special")) Ui.show({ kind: "words", icon: Icons.grid, text: Prefs.now.spaceNames[space] || "Workspace " + space }, 900)
}
