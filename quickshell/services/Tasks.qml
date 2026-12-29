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
    function send(window: var, workspace: string): void { Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.window.move({ workspace = ${Compositor.q(workspace)}, window = "address:${address(of(window))}" })`]); }
    // The music player of an app, if it is one.
    function player(entry: var): var { return Mpris.players.values.find(p => p.desktopEntry && (p.desktopEntry === entry?.id || p.desktopEntry.toLowerCase() === entry?.name.toLowerCase())) ?? null; }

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
