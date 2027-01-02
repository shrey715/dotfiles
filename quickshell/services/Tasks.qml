pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris

// Windows, the way a dock sees them: which are minimized, and what to do with them.
Singleton {
    id: root
    property var menu: null          // where the menu of a window is open: { x, y, screen }
    function of(window: var): HyprlandToplevel { return Hyprland.toplevels.values.find(h => h.wayland === window) ?? null; }
    function away(window: var): bool { return of(window)?.workspace?.name === "special:minimized"; }
    // The one you are in. Hyprland still says so of a minimized one when there is no other to go to.
    function inside(window: var): bool { return window.activated && !away(window); }
    function address(window: var): string { return "0x" + (window?.address ?? "").replace(/^0x/, ""); }
    function lua(what: string): void { Quickshell.execDetached(["hyprctl", "eval", what]); }

    function minimize(window: var): void { lua(`require("windows").minimize("${address(of(window))}")`); }
    function back(top: var): void { lua(`require("windows").back("${address(top)}")`); }
    function show(window: var): void { if (away(window)) back(of(window)); else lua(`require("windows").show("${address(of(window))}")`); }
    function send(window: var, workspace: string): void { Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${Compositor.q(workspace)}, window = "address:${address(of(window))}" })`); }
    // Every workspace up to the last one. Hyprland has no empty ones, apart from the first few, so those in between stand in
    // here, on the screen of the one before. Entering one, or sending a window there, makes it real.
    readonly property var spaces: {
        const out = [];
        for (const w of Hyprland.workspaces.values.filter(w => !w.name.startsWith("special")).sort((a, b) => a.id - b.id)) {
            const last = out[out.length - 1];
            if (last?.id > 0 && w.id - last.id <= 10)
                for (let n = last.id + 1; n < w.id; n++) out.push({ id: n, name: String(n), monitor: last.monitor, gone: true, active: false, focused: false, urgent: false, toplevels: { values: [] } });
            out.push(w);
        }
        return out;
    }
    function enter(space: var): void { if (space.gone) Hyprland.dispatch(`hl.dsp.focus({ workspace = ${Compositor.q(space.name)} })`); else space.activate(); }
    // The music player of an app, if it is one.
    function player(entry: var): var { return Media.players.find(p => p.desktopEntry && (p.desktopEntry === entry?.id || p.desktopEntry.toLowerCase() === entry?.name.toLowerCase())) ?? null; }

    // The button in an app's own title bar.
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "minimized") return;
            const [at, on] = event.data.split(",");
            if (on === "1") root.lua(`require("windows").minimize("0x${at.replace(/^0x/, "")}")`);
        }
    }
}
