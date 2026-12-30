pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Presets: what the interface is made of. Its colors, outlines, corners, what is filled, how numbers are set, what is drawn
// on the wallpaper, and which tiles lie where. A few come with the shell. From the first one you change on, all of them are
// yours, in ~/.config/desktop/looks.json. What a preset doesn't name is the usual.
Singleton {
    id: root
    readonly property var keys: ["ground", "ink", "tint", "round", "hair", "lineTone", "fillOn", "digits", "marks", "deskTiles", "deskSize", "deskGlass", "barGlass", "corner", "border", "gapOut"]
    // Its size, and its place: below 0 is from the right or from the bottom.
    function at(kind: string, w: int, h: int, x: int, y: int): var { return { kind, x, y, w, h }; }
    // `wallpaper` is a file, or its name in the folder of wallpapers.
    readonly property var stock: [
        { name: "Dots", wallpaper: "", values: {} },
        { name: "Survey", wallpaper: "dark-clouds", values: { ground: "#080806", ink: "#ece5c6", tint: "#d8b56a", lineTone: "#cdb27a", hair: 1.25, round: 0.85, marks: "survey", deskGlass: 0.55, barGlass: 0.8, border: 1,
            deskTiles: [at("weather", 2, 1, -4, 0), at("clock", 2, 1, -4, 1), at("date", 2, 2, -2, 0), at("music", 2, 1, -4, 2), at("system", 2, 1, -2, 2)] } },
        { name: "Paper", wallpaper: "circle-forest", values: { ground: "#f5f4f0", ink: "#131313", tint: "#e2352f", deskGlass: 0.8, barGlass: 0.94,
            deskTiles: [at("hero", 4, 1, 0, 0), at("quote", 2, 1, 0, 1), at("weather", 2, 1, -4, 0), at("date", 1, 1, -2, 0), at("battery", 1, 1, -1, 0), at("music", 2, 1, -4, 1), at("system", 2, 1, -2, 1)] } },
        { name: "Halftone", wallpaper: "red-moon", values: { ground: "#050505", marks: "print", deskGlass: 1, round: 0.9,
            deskTiles: [at("hero", 4, 1, 0, 0), at("quote", 2, 1, 0, 1), at("music", 2, 1, 0, -1), at("sound", 2, 1, 2, -1), at("weather", 2, 1, -4, -1), at("system", 2, 1, -2, -1)] } },
        { name: "Amber", wallpaper: "orange-rain", values: { ground: "#0c0700", ink: "#ffc46b", tint: "#ff7a2f", lineTone: "#a06a22", hair: 1, round: 0, fillOn: true, deskGlass: 0.72, barGlass: 0.85, corner: 0, border: 1,
            deskTiles: [at("clock", 2, 1, 0, -3), at("sound", 2, 1, 2, -3), at("system", 2, 1, 0, -2), at("weather", 2, 1, 2, -2), at("music", 2, 1, 0, -1), at("storage", 2, 1, 2, -1)] } },
        { name: "Mist", wallpaper: "gray-ridges", values: { ground: "#141618", ink: "#ffffff", tint: "#e6dcc6", digits: "thin", fillOn: true, round: 1.15, deskGlass: 0.5, barGlass: 0.55, border: 0,
            deskTiles: [at("hero", 4, 1, 0, 0), at("weather", 2, 1, 0, 1), at("music", 2, 1, 2, 1)] } }
    ]
    property var own: null           // yours, once there are any
    readonly property var list: own ?? stock
    property string active: ""       // the one in use
    property var drafts: ({})        // by name: what you changed and haven't saved, while another one is in use
    function find(name: string): var { return list.find(p => p.name === name) ?? null; }

    function full(values: var): var { return Object.assign(Prefs.pick(keys, Prefs.standard), Prefs.pick(keys.filter(k => k in values), values)); }
    function lean(values: var): var { return Prefs.pick(keys.filter(k => JSON.stringify(values[k]) !== JSON.stringify(Prefs.standard[k])), values); }
    function same(a: var, b: var): bool { return keys.every(k => JSON.stringify(a[k]) === JSON.stringify(b[k])); }
    function picture(preset: var): string { const w = preset.wallpaper ?? ""; return w.includes("/") ? w : w ? Walls.files.find(f => f.split("/").pop().startsWith(w + ".")) ?? "" : ""; }
    readonly property var current: ({ values: lean(Prefs.now), wallpaper: Paper.now })
    readonly property bool edited: {
        const p = find(active), wall = p ? picture(p) : "";
        return p !== null && (!same(full(p.values), Prefs.now) || wall !== "" && Prefs.now.wallMode === "one" && Paper.now !== "" && wall !== Paper.now);
    }
    // How one looks, with what you changed about it
    function look(preset: var): var { return preset.name === active ? current : drafts[preset.name] ?? preset; }

    // The widgets fade before they are somewhere else, and come back once the colors have changed (Theme.qml).
    property bool turning: false
    property var next: null
    Timer { id: soon; interval: 190; onTriggered: { root.next(); after.restart(); } }
    Timer { id: after; interval: Math.max(90, Theme.t(320)); onTriggered: root.turning = false }
    function wear(look: var): void {
        const wall = picture(look);
        Prefs.change(full(look.values));
        if (wall && wall !== Paper.now) Paper.hang(wall);
    }
    function turn(run: var): void { next = run; turning = true; soon.restart(); }

    // Your changes to the one before wait there, until you save or undo them.
    function keep(name: string, draft: var): void { const next = Object.assign({}, drafts); if (draft) next[name] = draft; else delete next[name]; drafts = next; }
    function use(preset: var): void {
        turn(() => {
            if (active) keep(active, edited ? current : null);
            active = preset.name;
            wear(drafts[preset.name] ?? preset);
            store();
            Events.tell("preset", active);
        });
    }
    function save(): void {
        own = list.map(p => p.name === active ? Object.assign({ name: active }, current) : p);
        keep(active, null);
        store();
    }
    function undo(): void { const p = find(active); if (p) turn(() => { keep(active, null); wear(p); store(); }); }
    function vacant(name: string): string { let n = name.trim(), i = 2; while (find(n)) n = name.trim() + " " + i++; return n; }
    function saveAs(name: string): string {
        const as = vacant(name), at = list.findIndex(p => p.name === active);
        own = [...list.slice(0, at + 1), Object.assign({ name: as }, current), ...list.slice(at + 1)];
        keep(active, null);
        active = as;
        store();
        return as;
    }
    function rename(preset: var, name: string): string {
        if (!name.trim() || name.trim() === preset.name) return preset.name;
        const as = vacant(name), draft = drafts[preset.name];
        own = list.map(p => p.name === preset.name ? Object.assign({}, p, { name: as }) : p);
        keep(preset.name, null);
        if (draft) keep(as, draft);
        if (active === preset.name) active = as;
        store();
        return as;
    }
    function drop(preset: var): void {
        if (list.length < 2) return;
        const was = { own, drafts, active };
        own = list.filter(p => p.name !== preset.name);
        keep(preset.name, null);
        if (active === preset.name) active = "";
        store();
        Undo.offer(preset.name + " deleted", () => { root.own = was.own; root.drafts = was.drafts; if (!root.active) root.active = was.active; root.store(); }, null);
    }
    // The ones that come with the shell, as they were. Those you made stay.
    function restore(): void {
        own = [...stock, ...list.filter(p => !stock.some(s => s.name === p.name))];
        for (const s of stock) if (s.name !== active) keep(s.name, null);
        store();
    }

    // After something was changed on the desktop itself
    function offer(): void { if (active && edited) Ui.show({ kind: "words", icon: Icons.grid, text: active + " edited", choice: "Save", run: () => save() }, 7000); }
    function store(): void { file.setText(JSON.stringify({ active, presets: own, drafts }, null, 2) + "\n"); }
    function start(): void { if (!active) active = list.find(p => same(full(p.values), Prefs.now))?.name ?? ""; }
    FileView {
        id: file
        path: Prefs.home + "/.config/desktop/looks.json"
        printErrors: false
        blockLoading: true
        onLoaded: {
            let all;
            try { all = JSON.parse(text()); } catch (e) { return; }
            // It was a list of only yours before 2026-12-29.
            if (Array.isArray(all)) { root.own = [...root.stock.filter(s => !all.some(l => l.name === s.name)), ...all.map(l => ({ name: l.name, values: root.lean(root.full(l.values ?? {})), wallpaper: l.wallpaper ?? "" }))]; return; }
            root.own = Array.isArray(all?.presets) && all.presets.length ? all.presets : null;
            root.drafts = all?.drafts ?? {};
            root.active = all?.active ?? "";
        }
    }
}
