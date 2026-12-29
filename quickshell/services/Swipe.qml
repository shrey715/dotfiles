pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

// Fingers that pull the overview open, and shut again: the same way once more, or back. Hyprland says where they are
// (hypr/still.lua).
Singleton {
    id: root
    function start(): void {}
    readonly property int far: 200           // pixels of the touchpad from shut to open, as in KDE
    property int from: 0                     // shut or open when they came down

    function begin(what: string): void {
        if (Ui.held) return;
        from = Ui.open === "overview" ? 1 : 0;
        Ui.pulling = true;
        Ui.pull = from;
        if (!from) Ui.survey(what, "");
    }
    // `px` is how far they went the way they started.
    function move(px: real): void { if (Ui.pulling) Ui.pull = from ? Math.min(1, 1 - px / far) : px > far ? 1 + Math.pow(px - far, 0.7) / far : Math.max(0, px / far); }
    // A flick counts by its direction, however short it is. Slower, it goes by how far you got.
    function end(speed: real): void {
        if (!Ui.pulling) return;
        const done = from ? 1 - Ui.pull : Ui.pull, on = speed > 250 || speed > -250 && done > 0.35, open = from ? !on : on;
        Ui.pulling = false;
        Ui.released((from ? -speed : speed) / far);
        if (!open) Ui.close();
        Ui.pull = -1;
    }
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "custom" || !event.data.startsWith("pull ")) return;
            const [, what, a, b] = event.data.split(" ");
            if (what === "from") root.begin(a === "windows" ? "windows" : "");
            else if (what === "to") root.move(Number(a));
            else root.end(Number(a));
        }
    }
}
