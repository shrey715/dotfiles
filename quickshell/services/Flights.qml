pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Windows that go into the dock and out of it, and that get another size: hypr/windows.lua says when, and desk/Flight.qml
// shows their picture meanwhile.
Singleton {
    id: root
    property int count: 0
    property var list: []            // { id, window, address, way: out, in or morph, at: [x, y, w, h], bar, screen }
    property var docks: ({})         // by screen: where the icon of a window is
    signal moved(address: string, at: var)     // where one that changes its size goes
    function start(): void {}
    function done(id: int): void { list = list.filter(f => f.id !== id); }
    // Straight to Hyprland. Starting hyprctl for it would take a frame or two.
    function lua(what: string, address: string): void { Hyprland.dispatch(`function() require("windows").${what}("${address}") end`); }
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "custom" || !event.data.startsWith("fly ")) return;
            const [, way, address, ...rest] = event.data.split(" "), [x, y, w, h, bar] = rest.map(Number);
            const m = Hyprland.monitors.values.find(m => x + w / 2 >= m.x && x + w / 2 < m.x + m.width / m.scale && y + h / 2 >= m.y && y + h / 2 < m.y + m.height / m.scale);
            const at = [x - (m?.x ?? 0), y - (m?.y ?? 0), w, h];
            if (way === "to") return root.moved(address, at);
            const window = Hyprland.toplevels.values.find(t => t.address.replace(/^0x/, "") === address.replace(/^0x/, ""));
            if (!window?.wayland || !m) return root.lua(way === "in" ? "landed" : "ready", address);
            root.list = [...root.list.filter(f => f.address !== address), { id: ++root.count, window, address, way, at, bar, screen: m.name }];
        }
    }
}
