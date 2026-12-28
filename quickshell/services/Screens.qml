pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs

// The monitors: where they are and how they show things. A change is only tried until you keep it.
Singleton {
    id: root
    property var list: []            // as they are now
    property var draft: []           // as you want them
    property string picked: ""       // the one whose settings are shown
    property int left: 0             // seconds until a trial ends
    readonly property var one: draft.find(s => s.name === picked) ?? draft[0] ?? null
    readonly property bool changed: JSON.stringify(draft.map(plain)) !== JSON.stringify(list.map(plain))
    property var before: []

    function plain(s: var): var { return [s.name, s.on, s.mode, s.scale, s.turn, s.x, s.y, s.mirror, s.cm, s.icc, s.deep, s.vrr]; }
    function refresh(): void { look.running = true; }
    // Size on the desktop, after scale and turning.
    function wide(s: var): real { return (s.turn % 2 ? s.height : s.width) / s.scale; }
    function tall(s: var): real { return (s.turn % 2 ? s.width : s.height) / s.scale; }

    function change(name: string, what: var): void {
        const next = draft.map(s => s.name === name ? Object.assign({}, s, what) : s);
        // One always stays on, and nothing can show the same as itself or as one that is off.
        if (!next.some(s => s.on && !s.mirror)) return;
        draft = settle(next, "x" in what ? name : "");
    }
    // Screens touch, without holes or overlap. The one that was moved goes to the nearest free edge.
    function settle(all: var, moved: string): var {
        const live = all.filter(s => s.on && !s.mirror);
        const order = moved ? [...live.filter(s => s.name !== moved), live.find(s => s.name === moved)] : live;
        const done = [];
        for (const s of order.filter(Boolean)) {
            if (done.length) {
                const w = wide(s), h = tall(s), clash = (x, y) => done.some(d => x < d.x + wide(d) - 1 && x + w > d.x + 1 && y < d.y + tall(d) - 1 && y + h > d.y + 1);
                const keep = (at, from, room, size) => { const v = Math.max(from - size + 200, Math.min(from + room - 200, at)); for (const line of [from, from + room - size, from + (room - size) / 2]) if (Math.abs(v - line) < 90) return line; return v; };
                let best = null;
                for (const d of done) for (const [x, y] of [[d.x + wide(d), keep(s.y, d.y, tall(d), h)], [d.x - w, keep(s.y, d.y, tall(d), h)], [keep(s.x, d.x, wide(d), w), d.y + tall(d)], [keep(s.x, d.x, wide(d), w), d.y - h]]) {
                    const far = Math.hypot(x - s.x, y - s.y);
                    if (!clash(x, y) && (!best || far < best.far)) best = { x, y, far };
                }
                if (best) { s.x = best.x; s.y = best.y; }
            }
            done.push(s);
        }
        const x0 = Math.min(...done.map(s => s.x)), y0 = Math.min(...done.map(s => s.y));
        for (const s of done) { s.x = Math.round(s.x - x0); s.y = Math.round(s.y - y0); }
        return all;
    }

    // ---- both, the same, or one of them

    readonly property string way: {
        const on = draft.filter(s => s.on);
        return draft.length < 2 ? "" : on.some(s => s.mirror) ? "same" : on.length > 1 ? "both" : on[0]?.name ?? "";
    }
    function arrange(how: string): void {
        const first = draft.find(s => s.name.startsWith("eDP")) ?? draft[0];
        draft = settle(draft.map(s => Object.assign({}, s, { on: how === "both" || how === "same" || s.name === how, mirror: how === "same" && s !== first ? first.name : "" })), "");
    }

    // ---- trying and keeping

    function put(all: var): void { Quickshell.execDetached(["hyprctl", "eval", all.map(s => s.on ? Prefs.screen(s) : `hl.monitor({ output = ${Compositor.q(s.name)}, disabled = true })`).join("\n")]); soon.restart(); }
    function attempt(): void { before = list; put(draft); left = 15; count.restart(); }
    function keep(): void { count.stop(); left = 0; Prefs.set("colors", draft.reduce((all, s) => Object.assign(all, { [s.description || s.name]: { cm: s.cm, icc: s.icc, deep: s.deep, vrr: s.vrr } }), {})); Prefs.set("monitors", draft.map(s => Prefs.pick(["name", "description", "on", "mode", "x", "y", "scale", "turn", "mirror", "cm", "icc", "deep", "vrr"], s))); soon.restart(); }
    function revert(): void { count.stop(); left = 0; draft = before; put(before); }
    function reset(): void { draft = list.map(s => Object.assign({}, s)); }
    Timer { id: count; interval: 1000; repeat: true; onTriggered: if (--root.left <= 0) root.revert() }
    Timer { id: soon; interval: 700; onTriggered: root.refresh() }

    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "monitoraddedv2" && event.name !== "monitorremovedv2") return;
            if (event.name === "monitoraddedv2" && Ui.settled && !root.left) Ui.show({ kind: "words", icon: Icons.screen, text: event.data.split(",").slice(2).join(",").split(" ").slice(0, 3).join(" ") + " connected" }, 3000);
            soon.restart();
        }
    }
    Process {
        id: look
        running: true
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let all;
                try { all = JSON.parse(text); } catch (e) { return; }
                const same = !root.changed;
                root.list = all.map(m => {
                    const modes = [...new Set((m.availableModes ?? []).map(x => x.replace(/Hz$/, "")))];
                    const now = `${m.width}x${m.height}@${m.refreshRate.toFixed(2)}`;
                    return Object.assign({ name: m.name, description: m.description, title: m.name.startsWith("eDP") ? "Laptop" : [m.make, m.model].filter(Boolean).join(" ") || m.name, on: !m.disabled, modes: m.disabled || modes.includes(now) ? modes : [now, ...modes], mode: m.disabled && modes.length ? modes[0] : now,
                        width: m.width || Number(modes[0]?.split("x")[0]), height: m.height || Number(modes[0]?.split(/[x@]/)[1]), scale: m.scale || 1, turn: m.transform % 4, x: m.x, y: m.y, mirror: m.mirrorOf === "none" ? "" : all.find(o => String(o.id) === String(m.mirrorOf))?.name ?? "", physical: m.physicalWidth, cm: "auto", icc: "", deep: false, vrr: 0, hdr: (m.sdrMaxLuminance ?? 0) > 0 && (m.maxLuminance ?? 0) > 300 }, Prefs.now.colors[m.description || m.name] ?? {});
                });
                if (same || root.draft.length !== root.list.length || root.left) root.draft = root.list.map(s => Object.assign({}, s));
                if (!root.list.some(s => s.name === root.picked)) root.picked = root.list.find(s => s.on && !s.name.startsWith("eDP"))?.name ?? root.list[0]?.name ?? "";
            }
        }
    }
}
