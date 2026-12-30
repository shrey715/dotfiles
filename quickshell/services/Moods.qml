pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs

// Several settings at once, and back again: for work, for films, for the evening. One starts when you ask for it, or by itself:
// at a time, in a Wi-Fi network, or while an app is open. One that you end yourself doesn't come back until its reason is over.
// A mode is { id, name, icon, by: "" | "time" | "wifi" | "app", from, to, days, wifi, app, set: { quiet, preset, power, awake, pace } }
Singleton {
    id: root
    function start(): void {}
    readonly property var list: Prefs.now.modes
    property string active: ""
    property bool asked: false       // by you, so nothing but you ends it
    property var before: null        // what it was: { quiet, preset, power, awake, pace }
    property string declined: ""     // ended by you while its reason was still there
    readonly property var now: find(active)
    function find(id: string): var { return list.find(m => m.id === id) ?? null; }

    // ---- what starts one

    SystemClock { id: clock; enabled: root.list.some(m => m.by === "time"); precision: SystemClock.Minutes }
    function during(m: var, at: date): bool {
        const n = at.getHours() * 60 + at.getMinutes(), t = w => { const [h, i] = (w || "0:0").split(":").map(Number); return h * 60 + i; }, a = t(m.from), b = t(m.to), late = a > b && n < b;
        const day = (at.getDay() + (late ? 6 : 0)) % 7;
        return (a <= b ? n >= a && n < b : n >= a || late) && (!m.days?.length || m.days.includes(day));
    }
    readonly property string wifi: Net.main?.connection ?? ""
    readonly property var open: list.some(m => m.by === "app") ? [...ToplevelManager.toplevels.values].map(w => Apps.entry(w.appId)?.id ?? w.appId) : []
    readonly property string due: list.find(m => m.by === "time" && during(m, clock.date) || m.by === "wifi" && m.wifi && m.wifi === wifi || m.by === "app" && m.app && open.includes(m.app))?.id ?? ""
    onDueChanged: settle.restart()
    Timer { id: settle; interval: 1200; onTriggered: root.follow() }
    function follow(): void {
        if (declined && declined !== due) declined = "";
        if (asked || due === active) return;
        if (due && due !== declined) begin(due, false); else if (!due && active) end(false);
    }

    // ---- on and off

    function toggle(id: string): void { if (active === id) end(true); else begin(id, true); }
    function begin(id: string, byYou: bool): void {
        const m = find(id);
        if (!m) return;
        if (active) back();
        const s = m.set ?? {};
        before = { quiet: Notifs.asked, preset: Flavors.active, power: PowerProfiles.profile, awake: Awake.on, pace: Prefs.now.pace };
        active = id;
        asked = byYou;
        if (s.quiet) Notifs.hush(true, 0);
        if (s.preset && s.preset !== Flavors.active && Flavors.find(s.preset)) Flavors.use(Flavors.find(s.preset));
        if (s.power in Buttons.modes && (s.power !== "performance" || PowerProfiles.hasPerformanceProfile)) PowerProfiles.profile = Buttons.modes[s.power];
        if (s.awake) Awake.start(0);
        if (s.still) Prefs.set("pace", 0);
        keep();
        Ui.show({ kind: "words", icon: Icons[m.icon] ?? Icons.sliders, text: m.name + " on" }, 1800);
        Events.tell("mode", m.name);
    }
    function end(byYou: bool): void {
        const m = now;
        if (byYou && active === due) declined = due;
        back();
        active = "";
        asked = false;
        keep();
        if (m) Ui.show({ kind: "words", icon: Icons[m.icon] ?? Icons.sliders, text: m.name + " off" }, 1800);
        Events.tell("mode", "");
        if (byYou) settle.restart();
    }
    // Only what the mode changed, and what you didn't change since
    function back(): void {
        const s = now?.set ?? {}, b = before;
        before = null;
        if (!b) return;
        if (s.quiet && Notifs.asked) Notifs.hush(b.quiet, 0);
        if (s.preset && Flavors.active === s.preset && b.preset && Flavors.find(b.preset)) Flavors.use(Flavors.find(b.preset));
        if (s.power in Buttons.modes && PowerProfiles.profile === Buttons.modes[s.power]) PowerProfiles.profile = b.power;
        if (s.awake && Awake.on && !b.awake) Awake.stop();
        if (s.still && Prefs.now.pace === 0) Prefs.set("pace", b.pace);
    }
    // It goes on after this shell starts again.
    function keep(): void { kept.setText(active ? JSON.stringify({ active, asked, before }) : ""); }
    FileView { id: kept; path: Quickshell.env("XDG_RUNTIME_DIR") + "/desk-mode.json"; printErrors: false; blockLoading: true; onLoaded: { try { const k = JSON.parse(text()); if (root.find(k.active) && !root.active) { root.active = k.active; root.asked = k.asked; root.before = k.before; } } catch (e) {} } }

    // ---- changing them

    function put(id: string, what: var): void { Prefs.set("modes", list.map(m => m.id === id ? Object.assign({}, m, what) : m)); }
    function add(name: string): string {
        const id = "m" + Date.now();
        Prefs.set("modes", [...list, { id, name: name.trim().slice(0, 24), icon: "sliders", by: "", set: {} }]);
        return id;
    }
    function drop(id: string): void { const was = list, name = find(id)?.name; if (active === id) end(true); Prefs.set("modes", list.filter(m => m.id !== id)); Undo.offer(name + " deleted", () => Prefs.set("modes", was), null); }
}
