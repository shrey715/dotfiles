pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The tiles there are for the desktop, and where they are: a grid that is as large as you make it. Each has the sizes it can have, in
// cells, and the first is the usual one.
Singleton {
    id: root
    readonly property int columns: Prefs.now.deskColumns
    readonly property int rows: Prefs.now.deskRows
    readonly property int cell: 168
    readonly property int gap: 14
    // How many cells the screen has room for
    function most(length: real, edges: real): int { return Math.floor((length - edges + gap) / (cell + gap)); }
    // Another size of the grid. What is in the corner it hangs in stays there, and what falls out gets another place.
    function grow(c: int, r: int): void {
        const dx = right ? c - columns : 0, dy = high ? 0 : r - rows;
        const moved = list.map(t => Object.assign({}, t, { x: t.x + dx, y: t.y + dy })), fits = t => t.x >= 0 && t.y >= 0 && t.x + t.w <= c && t.y + t.h <= r;
        const stay = moved.filter(fits);
        for (const t of moved.filter(t => !fits(t))) for (let i = 0; i < c * r; i++) { const x = i % c, y = Math.floor(i / c), next = Object.assign({}, t, { x, y }); if (fits(next) && !stay.some(o => o.y < y + t.h && y < o.y + o.h && x < o.x + o.w && o.x < x + t.w)) { stay.push(next); break; } }
        Prefs.change({ deskColumns: c, deskRows: r, deskTiles: stay });
    }
    readonly property var kinds: ({
        hero: { name: "Large clock", icon: Icons.hourglass, sizes: [[4, 1], [2, 1]] },
        clock: { name: "Clock", icon: Icons.hourglass, sizes: [[2, 1], [1, 1]] }, date: { name: "Date", icon: Icons.grid, sizes: [[1, 1], [2, 2]] },
        weather: { name: "Weather", icon: Icons.partly, sizes: [[2, 1], [1, 1], [2, 2]] }, agenda: { name: "Events", icon: Icons.list, sizes: [[2, 1], [2, 2]] },
        music: { name: "Music", icon: Icons.note, sizes: [[2, 1], [2, 2], [1, 1]] }, lyrics: { name: "Lyrics", icon: Icons.even, sizes: [[2, 1]] }, sound: { name: "Visualizer", icon: Icons.sound, sizes: [[2, 1], [1, 1], [4, 1]] },
        quote: { name: "Quote", icon: Icons.page, sizes: [[2, 1], [2, 2], [4, 1], [3, 1]] }, picture: { name: "Picture", icon: Icons.picture, sizes: [[1, 1], [2, 2]] }, system: { name: "System", icon: Icons.pulse, sizes: [[2, 1]] }, storage: { name: "Storage", icon: Icons.disk, sizes: [[2, 1]] },
        usage: { name: "Screen time", icon: Icons.eye, sizes: [[2, 1], [1, 1]] },
        processor: { name: "Processor", icon: Icons.pulse, sizes: [[1, 1]] }, memory: { name: "Memory", icon: Icons.box, sizes: [[1, 1]] }, battery: { name: "Battery", icon: Icons.bolt, sizes: [[1, 1]] }, phone: { name: "Phone", icon: Icons.phone, sizes: [[1, 1]] }
    })
    // With their size as `w` and `h`. Without one they have the usual.
    readonly property var list: (Array.isArray(Prefs.now.deskTiles) ? Prefs.now.deskTiles : []).filter(t => kinds[t.kind]).map(t => { const s = kinds[t.kind].sizes.find(s => s[0] === t.w && s[1] === t.h) ?? kinds[t.kind].sizes[0]; return { kind: t.kind, x: t.x, y: t.y, w: s[0], h: s[1] }; })
    readonly property var spare: Object.keys(kinds).filter(k => !list.some(t => t.kind === k))
    function size(kind: string): var { const t = list.find(t => t.kind === kind); return t ? [t.w, t.h] : kinds[kind]?.sizes[0] ?? [1, 1]; }

    // Would it lie in the grid, and on nothing but itself?
    function room(kind: string, x: int, y: int, w: int, h: int): bool {
        if (x < 0 || y < 0 || x + w > columns || y + h > rows) return false;
        return !list.some(t => t.kind !== kind && t.y < y + h && y < t.y + t.h && x < t.x + t.w && t.x < x + w);
    }
    function free(kind: string, x: int, y: int): bool { const [w, h] = size(kind); return room(kind, x, y, w, h); }
    // One of the same size that it could change places with
    function twin(kind: string, x: int, y: int): var { const [w, h] = size(kind); return list.find(t => t.kind !== kind && t.x === x && t.y === y && t.w === w && t.h === h) ?? null; }
    function move(kind: string, x: int, y: int): void {
        const mine = list.find(t => t.kind === kind);
        if (!mine) return;
        if (free(kind, x, y)) return store(list.map(t => t === mine ? Object.assign({}, t, { x, y }) : t));
        const there = twin(kind, x, y);
        if (there) store(list.map(t => t === mine ? Object.assign({}, t, { x, y }) : t === there ? Object.assign({}, t, { x: mine.x, y: mine.y }) : t));
    }
    // The next of its sizes that fits, here or a cell further left or up
    function resize(kind: string): void {
        const mine = list.find(t => t.kind === kind), all = kinds[kind].sizes, at = all.findIndex(s => s[0] === mine.w && s[1] === mine.h);
        for (let i = 1; i < all.length; i++) {
            const [w, h] = all[(at + i) % all.length];
            for (const y of [mine.y, mine.y - 1]) for (const x of [mine.x, mine.x - 1, mine.x - 2, mine.x - 3])
                if (room(kind, x, y, w, h)) return store(list.map(t => t === mine ? { kind, x, y, w, h } : t));
        }
    }
    // Near the place it was dropped, or in the first one with room. A smaller size if that is what fits.
    function add(kind: string, x: int, y: int): bool {
        for (const [w, h] of kinds[kind].sizes) {
            const all = [];
            for (let j = 0; j < rows; j++) for (let i = 0; i < columns; i++) if (room(kind, i, j, w, h)) all.push({ kind, x: i, y: j, w, h });
            if (!all.length) continue;
            all.sort((a, b) => Math.hypot(a.x - x, a.y - y) - Math.hypot(b.x - x, b.y - y));
            store([...list, all[0]]);
            return true;
        }
        return false;
    }
    function drop(kind: string): void { store(list.filter(t => t.kind !== kind)); }
    function store(next: var): void { Prefs.set("deskTiles", next); }

    // Which corner of the screen the grid is in, and how large it is there
    readonly property bool high: Prefs.now.deskSpot.endsWith("up")
    readonly property bool right: Prefs.now.deskSpot.startsWith("right")
    function fit(width: real, height: real, wide: real, tall: real): real { return Math.min(Prefs.now.deskSize, (height - 130) / tall, (width - 112) / wide); }

    readonly property url picture: Prefs.now.deskPicture ? "file://" + Prefs.now.deskPicture : Quickshell.shellPath("desk/cat.png")
    function choose(): void { ask.running = true; }
    Process {
        id: ask
        command: ["zenity", "--file-selection", "--title=Picture", "--file-filter=Pictures | *.png *.jpg *.jpeg *.webp *.gif *.svg"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) Prefs.set("deskPicture", text.trim()) }
    }
}
