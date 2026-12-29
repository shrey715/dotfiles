pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

// Alt + Tab. The windows in the order you used them, and the one that is chosen while Alt is held.
// Hyprland tells every press and the release over one connection, so a quick tap can't arrive the wrong way round.
Singleton {
    id: root
    property var order: []             // addresses, the latest first
    property var windows: []           // what is being chosen from
    property int at: 0
    property bool on: false            // Alt is held after a Tab
    property bool shown: false         // a moment later, so a quick tap only changes windows
    property string screen: ""

    Connections {
        target: Hyprland
        function onActiveToplevelChanged(): void {
            const now = Hyprland.activeToplevel?.address;
            if (now && !root.on) root.order = [now, ...root.order.filter(a => a !== now)].slice(0, 100);
        }
    }
    function step(by: int): void {
        if (!on) {
            if (Ui.held) return;
            const all = Hyprland.toplevels.values.filter(w => w.wayland && (!w.workspace?.name.startsWith("special") || w.workspace.name === "special:minimized"));
            const age = w => { const i = order.indexOf(w.address); return i < 0 ? 1000 + (w.lastIpcObject?.focusHistoryID ?? 0) : i; };
            windows = all.sort((a, b) => age(a) - age(b));
            if (!windows.length) return;
            Ui.close();
            Hyprland.refreshToplevels();
            screen = Hyprland.focusedMonitor?.name ?? "";
            // With nothing focused the first one is already another window.
            at = windows[0].activated && windows[0].workspace?.name !== "special:minimized" ? 0 : -1;
            on = true;
            late.restart();
        }
        at = (at + by + windows.length) % windows.length;
    }
    function choose(): void {
        if (!on) return;
        const window = windows[at];
        stop();
        if (window && window.workspace?.name === "special:minimized") return Tasks.back(window);
        if (window) Quickshell.execDetached(["hyprctl", "--batch", `dispatch hl.dsp.focus({ window = "address:0x${window.address.replace(/^0x/, "")}" }) ; dispatch hl.dsp.window.bring_to_top()`]);
    }
    function stop(): void { on = false; shown = false; late.stop(); }
    Timer { id: late; interval: 130; onTriggered: root.shown = true }

    GlobalShortcut { appid: "desktop"; name: "next"; onPressed: root.step(1) }
    GlobalShortcut { appid: "desktop"; name: "previous"; onPressed: root.step(-1) }
    GlobalShortcut { appid: "desktop"; name: "choose"; onPressed: root.choose(); onReleased: root.choose() }
}
