pragma Singleton

import Quickshell
import qs

// The presets that come with the shell. Each changes what the interface is made of: its colors, outlines, corners, what is
// filled, how numbers are set, what is drawn on the wallpaper, and which tiles lie where. What isn't named is the usual.
Singleton {
    id: root
    readonly property var keys: ["ground", "ink", "tint", "round", "hair", "lineTone", "fillOn", "digits", "marks", "deskTiles", "deskColumns", "deskRows", "deskSpot", "deskSize", "deskGlass", "barGlass", "corner", "border", "gapOut"]
    function at(kind: string, x: int, y: int, w: int, h: int): var { return { kind, x, y, w, h }; }
    readonly property var list: [
        { name: "Dots", wallpaper: "", values: {} },
        { name: "Survey", wallpaper: "dark-clouds", values: { ground: "#080806", ink: "#ece5c6", tint: "#d8b56a", lineTone: "#cdb27a", hair: 1.25, round: 0.85, marks: "survey", deskGlass: 0.55, barGlass: 0.8, border: 1, deskSpot: "rightup",
            deskTiles: [at("weather", 0, 0, 2, 1), at("clock", 0, 1, 2, 1), at("date", 2, 0, 2, 2), at("music", 0, 2, 2, 1), at("system", 2, 2, 2, 1)] } },
        { name: "Bloom", wallpaper: "blue-shop-street", values: { ground: "#15101d", ink: "#f8eff6", tint: "#f08cc0", fillOn: true, round: 1.3, digits: "thin", deskGlass: 0.55, barGlass: 0.75, corner: 16, deskSpot: "leftup",
            deskTiles: [at("music", 0, 0, 2, 2), at("weather", 2, 0, 2, 1), at("date", 2, 1, 1, 1), at("picture", 3, 1, 1, 1), at("clock", 0, 2, 2, 1), at("usage", 2, 2, 2, 1)] } },
        { name: "Paper", wallpaper: "circle-forest", values: { ground: "#f5f4f0", ink: "#131313", tint: "#e2352f", deskGlass: 0.8, barGlass: 0.94, deskSpot: "leftup",
            deskTiles: [at("hero", 0, 0, 4, 1), at("weather", 0, 1, 2, 1), at("date", 2, 1, 1, 1), at("battery", 3, 1, 1, 1), at("music", 0, 2, 2, 1), at("system", 2, 2, 2, 1)] } },
        { name: "Halftone", wallpaper: "red-moon", values: { ground: "#050505", marks: "print", deskGlass: 1, deskSpot: "leftup", round: 0.9,
            deskTiles: [at("hero", 0, 0, 4, 1), at("music", 0, 1, 2, 1), at("weather", 2, 1, 2, 1), at("system", 0, 2, 2, 1), at("sound", 2, 2, 2, 1)] } },
        { name: "Blueprint", wallpaper: "shop-at-night", values: { ground: "#061226", ink: "#dce8ff", tint: "#6fb1ff", lineTone: "#5f8fd6", hair: 1, round: 0.3, marks: "grid", deskGlass: 0.7, barGlass: 0.9, corner: 3, border: 1, deskSpot: "rightdown",
            deskTiles: [at("clock", 0, 0, 2, 1), at("system", 2, 0, 2, 1), at("weather", 0, 1, 2, 2), at("date", 2, 1, 2, 2)] } },
        { name: "Amber", wallpaper: "orange-rain", values: { ground: "#0c0700", ink: "#ffc46b", tint: "#ff7a2f", lineTone: "#a06a22", hair: 1, round: 0, fillOn: true, deskGlass: 0.72, barGlass: 0.85, corner: 0, border: 1, deskSpot: "leftdown",
            deskTiles: [at("clock", 0, 0, 2, 1), at("sound", 2, 0, 2, 1), at("system", 0, 1, 2, 1), at("weather", 2, 1, 2, 1), at("music", 0, 2, 2, 1), at("storage", 2, 2, 2, 1)] } },
        { name: "Mist", wallpaper: "gray-ridges", values: { ground: "#141618", ink: "#ffffff", tint: "#e6dcc6", digits: "thin", fillOn: true, round: 1.15, deskGlass: 0.5, barGlass: 0.55, border: 0, deskSpot: "leftup",
            deskTiles: [at("hero", 0, 0, 4, 1), at("weather", 0, 1, 2, 1), at("music", 2, 1, 2, 1)] } }
    ]
    function values(flavor: var): var { return Object.assign(Prefs.pick(keys, Prefs.standard), flavor.values); }
    function same(a: var, b: var): bool { return keys.every(k => JSON.stringify(a[k]) === JSON.stringify(b[k])); }
    readonly property string now: list.find(f => same(values(f), Prefs.now))?.name ?? ""
    function file(flavor: var): string { return Walls.files.find(f => f.split("/").pop().startsWith(flavor.wallpaper + ".")) ?? ""; }
    function use(flavor: var): void {
        // Your own arrangement isn't lost: it waits among the presets.
        if (!now && Prefs.changed(keys) && !Prefs.looks.some(l => same(l.values, Prefs.now))) Prefs.saveLook("Before");
        Prefs.change(values(flavor));
        const wall = flavor.wallpaper ? file(flavor) : "";
        if (wall && wall !== Prefs.wallpaper) Prefs.hang(wall);
    }
}
