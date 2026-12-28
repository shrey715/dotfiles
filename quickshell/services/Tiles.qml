pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The tiles there are for the desktop, and where they are: a grid of four by three. Some are two cells wide.
Singleton {
    id: root
    readonly property int columns: 4
    readonly property int rows: 3
    readonly property var kinds: ({
        clock: { name: "Clock", icon: Icons.hourglass, w: 2 }, date: { name: "Date", icon: Icons.grid, w: 1 }, weather: { name: "Weather", icon: Icons.partly, w: 1 }, agenda: { name: "Events", icon: Icons.list, w: 2 },
        music: { name: "Music", icon: Icons.note, w: 2 }, lyrics: { name: "Lyrics", icon: Icons.even, w: 2 }, sound: { name: "Visualizer", icon: Icons.sound, w: 2 }, picture: { name: "Picture", icon: Icons.picture, w: 1 }, storage: { name: "Storage", icon: Icons.disk, w: 2 },
        processor: { name: "Processor", icon: Icons.pulse, w: 1 }, memory: { name: "Memory", icon: Icons.box, w: 1 }, battery: { name: "Battery", icon: Icons.bolt, w: 1 }, phone: { name: "Phone", icon: Icons.phone, w: 1 }
    })
    readonly property var list: Prefs.now.deskTiles.filter(t => kinds[t.kind])
    readonly property var spare: Object.keys(kinds).filter(k => !list.some(t => t.kind === k))
    function wide(kind: string): int { return kinds[kind]?.w ?? 1; }

    // Would it lie in the grid, and on nothing but `but`?
    function free(kind: string, x: int, y: int, but: string): bool {
        if (x < 0 || y < 0 || x + wide(kind) > columns || y >= rows) return false;
        return !list.some(t => t.kind !== kind && t.kind !== but && t.y === y && x < t.x + wide(t.kind) && t.x < x + wide(kind));
    }
    // To another place. If one of the same size is there, they change places.
    function move(kind: string, x: int, y: int): void {
        const mine = list.find(t => t.kind === kind);
        if (free(kind, x, y, "")) return store([...list.filter(t => t !== mine), { kind, x, y }]);
        const there = list.find(t => t !== mine && t.y === y && t.x === x && wide(t.kind) === wide(kind));
        if (mine && there) store(list.map(t => t === mine ? { kind, x, y } : t === there ? { kind: t.kind, x: mine.x, y: mine.y } : t));
    }
    // Near the place it was dropped, or in the first one with room
    function add(kind: string, x: int, y: int): bool {
        const all = [];
        for (let j = 0; j < rows; j++) for (let i = 0; i < columns; i++) if (free(kind, i, j, "")) all.push({ kind, x: i, y: j });
        if (!all.length) return false;
        all.sort((a, b) => Math.hypot(a.x - x, a.y - y) - Math.hypot(b.x - x, b.y - y));
        store([...list, all[0]]);
        return true;
    }
    function drop(kind: string): void { store(list.filter(t => t.kind !== kind)); }
    function store(next: var): void { Prefs.set("deskTiles", next); }

    readonly property url picture: Prefs.now.deskPicture ? "file://" + Prefs.now.deskPicture : Quickshell.shellPath("desk/cat.png")
    function choose(): void { ask.running = true; }
    Process {
        id: ask
        command: ["zenity", "--file-selection", "--title=Picture", "--file-filter=Pictures | *.png *.jpg *.jpeg *.webp *.gif *.svg"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) Prefs.set("deskPicture", text.trim()) }
    }
}
