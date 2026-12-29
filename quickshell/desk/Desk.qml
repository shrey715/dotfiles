pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.parts
import qs.services

// On the wallpaper, under every window: the tiles you chose, and your notes.
PanelWindow {
    id: root
    required property string monitor      // by name: `screen` changes when this hides, and that would go in circles
    readonly property bool seen: !(Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace?.toplevels.values.length)

    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    // Gone while windows cover it, and its pixels with it
    visible: (seen || board.opacity > 0) && !lifting.running
    Timer { id: lifting; interval: 40 }
    Connections { target: Ui; function onUnder(): void { lifting.restart(); } }
    color: "transparent"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "desk"

    Item {
        id: board
        anchors.fill: parent
        opacity: root.seen && !Flavors.turning ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Flavors.turning ? 170 : 260 } }

        Sticky {
            anchors.fill: parent
            monitor: root.monitor
            seen: root.seen
            TileGrid {
                live: root.seen
                onAsked: (kind, x, y) => menu.open(kind, x, y)
                visible: Ui.open !== "arrange" || Ui.page !== "desktop" || Ui.screen !== root.monitor
            }
        }
        TileMenu { id: menu; monitor: root.monitor; enabled: root.seen }
    }
    property bool counted: false
    onSeenChanged: count(seen)
    Component.onCompleted: count(seen)
    Component.onDestruction: count(false)
    function count(on: bool): void { if (on !== counted) { counted = on; const by = on ? 1 : -1; Machine.watchers += by; Disks.watchers += by; Media.watchers += by; } }
}
