pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The presets that come with the shell. Each changes what the interface is made of: its colors, outlines, corners, what is
// filled, how numbers are set, what is drawn on the wallpaper, and which tiles lie where. What isn't named is the usual.
Singleton {
    id: root
    readonly property var keys: ["ground", "ink", "tint", "round", "hair", "lineTone", "fillOn", "digits", "marks", "deskTiles", "deskSize", "deskGlass", "barGlass", "corner", "border", "gapOut"]
    // Its size, and its place: below 0 is from the right or from the bottom.
    function at(kind: string, w: int, h: int, x: int, y: int): var { return { kind, x, y, w, h }; }
    readonly property var list: [
        { name: "Dots", wallpaper: "", values: {} },
        { name: "Survey", wallpaper: "dark-clouds", values: { ground: "#080806", ink: "#ece5c6", tint: "#d8b56a", lineTone: "#cdb27a", hair: 1.25, round: 0.85, marks: "survey", deskGlass: 0.55, barGlass: 0.8, border: 1,
            deskTiles: [at("weather", 2, 1, -4, 0), at("clock", 2, 1, -4, 1), at("date", 2, 2, -2, 0), at("music", 2, 1, -4, 2), at("system", 2, 1, -2, 2)] } },
        { name: "Bloom", wallpaper: "blue-shop-street", values: { ground: "#15101d", ink: "#f8eff6", tint: "#f08cc0", fillOn: true, round: 1.3, digits: "thin", deskGlass: 0.55, barGlass: 0.75, corner: 16,
            deskTiles: [at("music", 2, 2, 0, 0), at("weather", 2, 1, 2, 0), at("date", 1, 1, 2, 1), at("picture", 1, 1, 3, 1), at("clock", 2, 1, 0, 2), at("usage", 2, 1, 2, 2)] } },
        { name: "Paper", wallpaper: "circle-forest", values: { ground: "#f5f4f0", ink: "#131313", tint: "#e2352f", deskGlass: 0.8, barGlass: 0.94,
            deskTiles: [at("hero", 4, 1, 0, 0), at("quote", 2, 1, 0, 1), at("weather", 2, 1, -4, 0), at("date", 1, 1, -2, 0), at("battery", 1, 1, -1, 0), at("music", 2, 1, -4, 1), at("system", 2, 1, -2, 1)] } },
        { name: "Halftone", wallpaper: "red-moon", values: { ground: "#050505", marks: "print", deskGlass: 1, round: 0.9,
            deskTiles: [at("hero", 4, 1, 0, 0), at("quote", 2, 1, 0, 1), at("music", 2, 1, 0, -1), at("sound", 2, 1, 2, -1), at("weather", 2, 1, -4, -1), at("system", 2, 1, -2, -1)] } },
        { name: "Blueprint", wallpaper: "shop-at-night", values: { ground: "#061226", ink: "#dce8ff", tint: "#6fb1ff", lineTone: "#5f8fd6", hair: 1, round: 0.3, marks: "grid", deskGlass: 0.7, barGlass: 0.9, corner: 3, border: 1,
            deskTiles: [at("clock", 2, 1, -4, -3), at("system", 2, 1, -2, -3), at("weather", 2, 2, -4, -2), at("date", 2, 2, -2, -2)] } },
        { name: "Amber", wallpaper: "orange-rain", values: { ground: "#0c0700", ink: "#ffc46b", tint: "#ff7a2f", lineTone: "#a06a22", hair: 1, round: 0, fillOn: true, deskGlass: 0.72, barGlass: 0.85, corner: 0, border: 1,
            deskTiles: [at("clock", 2, 1, 0, -3), at("sound", 2, 1, 2, -3), at("system", 2, 1, 0, -2), at("weather", 2, 1, 2, -2), at("music", 2, 1, 0, -1), at("storage", 2, 1, 2, -1)] } },
        { name: "Mist", wallpaper: "gray-ridges", values: { ground: "#141618", ink: "#ffffff", tint: "#e6dcc6", digits: "thin", fillOn: true, round: 1.15, deskGlass: 0.5, barGlass: 0.55, border: 0,
            deskTiles: [at("hero", 4, 1, 0, 0), at("weather", 2, 1, 0, 1), at("music", 2, 1, 2, 1)] } }
    ]
    function values(flavor: var): var { return Object.assign(Prefs.pick(keys, Prefs.standard), flavor.values); }
    function same(a: var, b: var): bool { return keys.every(k => JSON.stringify(a[k]) === JSON.stringify(b[k])); }
    readonly property string now: list.find(f => same(values(f), Prefs.now))?.name ?? ""
    function picture(flavor: var): string { return Walls.files.find(f => f.split("/").pop().startsWith(flavor.wallpaper + ".")) ?? ""; }
    // The widgets fade before they are somewhere else.
    property bool turning: false
    property var next: null
    Timer { id: soon; interval: 190; onTriggered: { root.next(); after.restart(); } }
    Timer { id: after; interval: 90; onTriggered: root.turning = false }
    function turn(run: var): void { next = run; turning = true; soon.restart(); }
    function use(flavor: var): void { turn(() => put(flavor)); }
    function put(flavor: var): void {
        // Your own arrangement isn't lost: it waits among the presets.
        if (!now && Prefs.changed(keys) && !mine.some(l => same(l.values, Prefs.now))) save("Before");
        Prefs.change(values(flavor));
        const wall = flavor.wallpaper ? picture(flavor) : "";
        if (wall && wall !== Paper.now) Paper.hang(wall);
    }

    // ---- your own, saved under a name

    readonly property var kept: {
        let all = [];
        for (const p of Prefs.parts) if (["Personalization", "Widgets", "Colors", "Windows", "Dock", "Top bar", "Title bars"].includes(p.name)) all = all.concat(p.keys ?? []);
        return all;
    }
    property var mine: []           // { name, values, wallpaper }
    function save(name: string): void {
        mine = [...mine.filter(l => l.name !== name), { name, values: Prefs.pick(kept, Prefs.now), wallpaper: Paper.now }];
        file.setText(JSON.stringify(mine, null, 2) + "\n");
    }
    function drop(name: string): void { mine = mine.filter(l => l.name !== name); file.setText(JSON.stringify(mine, null, 2) + "\n"); }
    function wear(look: var): void { turn(() => { Prefs.change(look.values); if (look.wallpaper && look.wallpaper !== Paper.now) Paper.hang(look.wallpaper); }); }
    FileView { id: file; path: Prefs.home + "/.config/desktop/looks.json"; printErrors: false; blockLoading: true; onLoaded: { try { root.mine = JSON.parse(text()); } catch (e) {} } }
}
