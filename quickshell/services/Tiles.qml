pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The tiles there are for the desktop, and where they are, in a grid that covers the screen. Each has the sizes it can have,
// in cells, and the first is the usual one.
Singleton {
    id: root
    readonly property int cell: 168
    readonly property int gap: 14
    readonly property int step: cell + gap
    // As many as the smallest screen has room for. A larger one shows the same, larger.
    readonly property int columns: count(s => s.width - 112)
    readonly property int rows: count(s => s.height - 144)
    function count(room: var): int { return Math.max(4, Math.floor((Math.min(...Quickshell.screens.map(room), 1e5) / Prefs.now.deskSize + gap) / step)); }
    readonly property var kinds: Object.assign({}, stock, Own.kinds)     // and yours
    // The file of one that comes with the shell
    function source(kind: string): string { const f = ({ processor: "Ring", memory: "Ring", battery: "Ring", phone: "Ring" })[kind] ?? kind.charAt(0).toUpperCase() + kind.slice(1); return f + "Tile.qml"; }
    readonly property var stock: ({
        hero: { name: "Large clock", icon: Icons.hourglass, sizes: [[4, 1], [2, 1]] },
        clock: { name: "Clock", icon: Icons.hourglass, sizes: [[2, 1], [1, 1]] }, date: { name: "Date", icon: Icons.grid, sizes: [[1, 1], [2, 2]] },
        weather: { name: "Weather", icon: Icons.partly, sizes: [[2, 1], [1, 1], [2, 2]] }, agenda: { name: "Events", icon: Icons.list, sizes: [[2, 1], [2, 2]] },
        music: { name: "Music", icon: Icons.note, sizes: [[2, 1], [2, 2], [1, 1]] }, lyrics: { name: "Lyrics", icon: Icons.even, sizes: [[2, 1]] }, sound: { name: "Visualizer", icon: Icons.sound, sizes: [[2, 1], [1, 1], [4, 1]] },
        quote: { name: "Quote", icon: Icons.page, sizes: [[2, 1], [2, 2], [4, 1], [3, 1]] }, picture: { name: "Picture", icon: Icons.picture, sizes: [[1, 1], [2, 2]] }, system: { name: "System", icon: Icons.pulse, sizes: [[2, 1]] }, storage: { name: "Storage", icon: Icons.disk, sizes: [[2, 1]] },
        year: { name: "Year", icon: Icons.grid, sizes: [[2, 1], [4, 1], [1, 1]] },
        usage: { name: "Screen time", icon: Icons.eye, sizes: [[2, 1], [1, 1]] },
        processor: { name: "Processor", icon: Icons.pulse, sizes: [[1, 1]] }, memory: { name: "Memory", icon: Icons.box, sizes: [[1, 1]] }, battery: { name: "Battery", icon: Icons.bolt, sizes: [[1, 1]] }, phone: { name: "Phone", icon: Icons.phone, sizes: [[1, 1]] }
    })
    // Their places are kept from the edge they are closest to: below 0 is from the right or from the bottom. So they stay
    // there on another screen and in another size. One that has no room then gets another place, or waits in the tray.
    readonly property var list: {
        const out = [];
        for (const t of Array.isArray(Prefs.now.deskTiles) ? Prefs.now.deskTiles : []) {
            const kind = kinds[t.kind];
            if (!kind || out.some(o => o.kind === t.kind)) continue;
            const [w, h] = kind.sizes.find(s => s[0] === t.w && s[1] === t.h) ?? kind.sizes[0];
            const place = nearest(out, t.x < 0 ? columns + t.x : t.x, t.y < 0 ? rows + t.y : t.y, w, h);
            if (place) out.push(Object.assign({ kind: t.kind, x: place.x, y: place.y, w, h }, dress(t)));
        }
        return out;
    }
    // The colors one was given: what is behind it, what is written on it, and its accent
    function dress(t: var): var {
        const out = {}, hex = /^#[0-9a-f]{6}$/i;
        if (["none", "dark", "light", "accent"].includes(t.fill) || hex.test(t.fill)) out.fill = t.fill;
        if (["dark", "light"].includes(t.ink)) out.ink = t.ink;
        if (hex.test(t.tint)) out.tint = t.tint;
        return out;
    }
    // What one looks like, by what you chose for it and what it is without that. The tile and its menu both ask here.
    function bed(t: var): string { return t.fill ?? (t.kind === "hero" ? "none" : Prefs.now.fillOn && t.kind === "date" && t.w === 1 ? "accent" : Prefs.now.deskFill); }
    function base(t: var): color { return behind(bed(t), t.tint ?? Theme.second); }
    // The text you chose, unless it couldn't be read there. `bare` is without anything behind it.
    function ink(t: var, bare: bool): color {
        const wish = t.ink === "dark" ? Theme.deep : Theme.pale, on = base(t);
        if (t.ink !== undefined && (bare || apart(wish, on))) return wish;
        return bare ? Walls.inkAt((t.x ?? 0) / columns, (t.y ?? 0) / rows, (t.w ?? 1) / columns, (t.h ?? 1) / rows) : ["", "none"].includes(bed(t)) ? Theme.ink : Theme.over(on);
    }
    // Some have no color of their own: their accent is their text until you choose one.
    function plain(t: var): bool { return ["sound", "lyrics", "picture"].includes(t.kind) || t.w === 1 && ["clock", "music"].includes(t.kind); }
    function hue(t: var, bare: bool): color { return t.tint ?? (plain(t) && bed(t) !== "accent" ? ink(t, bare) : Theme.second); }
    // What is behind one, and whether something can be read on it
    function behind(fill: string, tint: color): color { return ({ dark: Theme.deep, light: Theme.pale, accent: tint })[fill] ?? (fill.startsWith("#") ? fill : Theme.ground); }
    function apart(a: color, b: color): bool { return Math.abs(Theme.weight(a) - Theme.weight(b)) > 0.25; }
    function legible(t: var, ink: string): bool { return !t || bed(t) === "none" || apart(ink === "dark" ? Theme.deep : Theme.pale, base(t)); }
    function paint(kind: string, what: var): void { Prefs.set("deskTiles", Prefs.now.deskTiles.map(o => o.kind !== kind ? o : Object.assign({ kind, x: o.x, y: o.y, w: o.w, h: o.h }, dress(Object.assign({}, o, what))))); }
    // How large the grid is drawn on a screen, and where the time is on it: its middle, and how far its dots are apart. The lock
    // screen begins and ends there. `long` is how wide the time is with its dots 1 apart.
    function fit(wide: real, high: real): real { return Math.min((wide - 112) / (columns * step - gap), (high - 144) / (rows * step - gap), Prefs.now.deskSize * 1.12); }
    function time(wide: real, high: real, span: real): var {
        const t = list.find(t => t.kind === "hero") ?? list.find(t => t.kind === "clock" && t.w === 2);
        if (!t) return null;
        const k = fit(wide, high), bare = bed(t) === "none", pitch = t.kind === "clock" ? 12 : t.w > 2 ? bare ? 20 : 19 : bare ? 13 : 12;
        const x = t.x * step + (t.kind === "clock" ? (t.w * step - gap) / 2 : (bare ? 0 : 24) + span * pitch / 2), y = t.y * step + (t.kind === "clock" ? 26 + pitch * 3.5 : (t.h * step - gap) / 2);
        return { x: wide / 2 + (x - (columns * step - gap) / 2) * k, y: high / 2 + 6 + (y - (rows * step - gap) / 2) * k, pitch: pitch * k };
    }
    readonly property var spare: Object.keys(kinds).filter(k => !list.some(t => t.kind === k))
    function size(kind: string): var { const t = list.find(t => t.kind === kind); return t ? [t.w, t.h] : kinds[kind]?.sizes[0] ?? [1, 1]; }

    // Would it lie in the grid, and on none of these?
    function room(among: var, x: int, y: int, w: int, h: int): bool {
        return x >= 0 && y >= 0 && x + w <= columns && y + h <= rows && !among.some(t => t.y < y + h && y < t.y + t.h && x < t.x + t.w && t.x < x + w);
    }
    function nearest(among: var, x: int, y: int, w: int, h: int): var {
        if (room(among, x, y, w, h)) return { x, y };
        let best = null;
        for (let j = 0; j <= rows - h; j++) for (let i = 0; i <= columns - w; i++) {
            const far = Math.hypot(i - x, j - y);
            if ((!best || far < best.far) && room(among, i, j, w, h)) best = { x: i, y: j, far };
        }
        return best;
    }
    function but(kind: string): var { return list.filter(t => t.kind !== kind); }
    function free(kind: string, x: int, y: int): bool { const [w, h] = size(kind); return room(but(kind), x, y, w, h); }
    // One of the same size that it could change places with
    function twin(kind: string, x: int, y: int): var { const [w, h] = size(kind); return list.find(t => t.kind !== kind && t.x === x && t.y === y && t.w === w && t.h === h) ?? null; }
    function move(kind: string, x: int, y: int): void {
        const mine = list.find(t => t.kind === kind), there = twin(kind, x, y);
        if (!mine || !there && !free(kind, x, y)) return;
        store(list.map(t => t === mine ? Object.assign({}, t, { x, y }) : t === there ? Object.assign({}, t, { x: mine.x, y: mine.y }) : t));
    }
    // The next of its sizes that fits, as close as it can be
    function resize(kind: string): void {
        const mine = list.find(t => t.kind === kind), all = kinds[kind].sizes, at = all.findIndex(s => s[0] === mine.w && s[1] === mine.h);
        for (let i = 1; i < all.length; i++) {
            const [w, h] = all[(at + i) % all.length], place = nearest(but(kind), mine.x, mine.y, w, h);
            if (place) return store(list.map(t => t === mine ? Object.assign({}, t, { x: place.x, y: place.y, w, h }) : t));
        }
    }
    // Near the place it was dropped. A smaller size if that is what fits.
    function add(kind: string, x: int, y: int): void {
        for (const [w, h] of kinds[kind].sizes) {
            const place = nearest(list, x, y, w, h);
            if (place) return store([...list, { kind, x: place.x, y: place.y, w, h }]);
        }
    }
    function drop(kind: string): void {
        const was = Prefs.now.deskTiles;
        store(but(kind));
        Undo.offer(kinds[kind].name + " removed", () => Prefs.set("deskTiles", was), null);
    }
    function store(next: var): void {
        // One that stays where it is keeps the edge it belongs to.
        const old = t => list.some(o => o.kind === t.kind && o.x === t.x && o.y === t.y && o.w === t.w && o.h === t.h) ? Prefs.now.deskTiles.find(o => o.kind === t.kind) : null;
        Prefs.set("deskTiles", next.map(t => old(t) ?? Object.assign({ kind: t.kind, x: t.x + t.w / 2 > columns / 2 ? t.x - columns : t.x, y: t.y + t.h / 2 > rows / 2 ? t.y - rows : t.y, w: t.w, h: t.h }, dress(t))));
    }

    readonly property url picture: Prefs.now.deskPicture ? "file://" + Prefs.now.deskPicture : Quickshell.shellPath("desk/cat.png")
    function choose(): void { ask.running = true; }
    Process {
        id: ask
        command: [Prefs.files, "--title=Picture", "--file-filter=Pictures | *.png *.jpg *.jpeg *.webp *.gif *.svg"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) Prefs.set("deskPicture", text.trim()) }
    }
}
