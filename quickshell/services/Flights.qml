pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Windows on their way into the dock and out of it. hypr/windows.lua says when, and desk/Flight.qml shows them.
Singleton {
    id: root
    property int count: 0
    property var list: []            // { id, window, address, out, x, y, w, h, screen }
    property var docks: ({})         // by screen: where the icon of a window is
    function start(): void {}
    function done(flight: var): void { list = list.filter(f => f.id !== flight.id); }
    function lua(what: string, flight: var): void { Tasks.lua(`require("windows").${what}("${flight.address}")`); }
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "custom" || !event.data.startsWith("fly ")) return;
            const [, way, address, ...at] = event.data.split(" "), [x, y, w, h] = at.map(Number);
            const window = Hyprland.toplevels.values.find(t => t.address.replace(/^0x/, "") === address.replace(/^0x/, ""));
            const m = Hyprland.monitors.values.find(m => x + w / 2 >= m.x && x + w / 2 < m.x + m.width / m.scale && y + h / 2 >= m.y && y + h / 2 < m.y + m.height / m.scale);
            const flight = { id: ++root.count, window, address, out: way === "out", x: x - (m?.x ?? 0), y: y - (m?.y ?? 0), w, h, screen: m?.name ?? "" };
            if (!window?.wayland || !m) return root.lua(flight.out ? "ready" : "landed", flight);
            root.list = [...root.list.filter(f => f.address !== address), flight];
        }
    }
}
