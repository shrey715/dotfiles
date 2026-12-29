pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

// Fingers that pull the overview open, and shut again the way it came. Hyprland says where they are (hypr/after.lua).
Singleton {
    id: root
    function start(): void {}
    readonly property int far: 300           // pixels of the touchpad from shut to open
    readonly property var back: ({ UP: "DOWN", DOWN: "UP", LEFT: "RIGHT", RIGHT: "LEFT" })
    property string came: ""                 // which way the fingers went when it opened
    property int from: 0                     // shut or open when they came down
    property int sense: 1                    // and with this they open or shut it

    function begin(what: string, way: string): void {
        const open = Ui.open === "overview";
        if (Ui.held) return;
        if (!open) came = way;
        else if (!came) came = Ui.page === "windows" ? "DOWN" : "UP";
        sense = open && way === back[came] ? -1 : 1;
        from = open ? 1 : 0;
        Ui.pulling = true;
        Ui.pull = from;
        if (!open) Ui.survey(what, "");
    }
    function move(px: real): void {
        if (!Ui.pulling) return;
        const at = from + sense * px / far;
        Ui.pull = at > 1 ? 1 + Math.pow((at - 1) * far, 0.7) / far : Math.max(0, at);
    }
    // Where it goes depends on where it would have come to rest, so a short flick is enough.
    function end(speed: real): void {
        if (!Ui.pulling) return;
        const fast = sense * speed / far, open = Ui.pull + fast * 0.16 > 0.5;
        Ui.pulling = false;
        Ui.released(fast);
        if (!open) Ui.close();
        Ui.pull = -1;
    }
    // Opened by a key, there was no way yet
    Connections { target: Ui; function onOpenChanged(): void { if (Ui.open !== "overview") root.came = ""; } }
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "custom" || !event.data.startsWith("pull ")) return;
            const [, what, a, b] = event.data.split(" ");
            if (what === "from") root.begin(a === "windows" ? "windows" : "", b);
            else if (what === "to") root.move(Number(a));
            else root.end(Number(a));
        }
    }
}
