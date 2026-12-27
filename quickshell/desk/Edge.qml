import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs

// Where a window you drag to an edge would go. hypr/edges.lua says so.
PanelWindow {
    id: root
    required property string monitor
    property var spot: null          // [x, y, width, height] on all screens together
    readonly property var at: Hyprland.monitors.values.find(m => m.name === monitor) ?? null
    readonly property bool on: spot !== null && at !== null && spot[0] >= at.x - 1 && spot[0] < at.x + at.width / at.scale && spot[1] >= at.y - 1 && spot[1] < at.y + at.height / at.scale
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "custom" || !event.data.startsWith("edge ")) return;
            const said = event.data.slice(5);
            root.spot = said === "none" ? null : said.split(" ").map(Number);
        }
    }
    onSpotChanged: place()
    onOnChanged: place()
    function place(): void { if (!spot || !on) return; ghost.x = spot[0] - at.x; ghost.y = spot[1] - at.y; ghost.width = spot[2]; ghost.height = spot[3]; }

    visible: on || ghost.opacity > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "edge"
    Rectangle {
        id: ghost
        radius: 14
        color: Qt.alpha(Theme.ink, 0.13)
        border { width: 2; color: Theme.second }
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 130 } }
        Behavior on x { enabled: ghost.opacity > 0; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: ghost.opacity > 0; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on width { enabled: ghost.opacity > 0; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: ghost.opacity > 0; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }
}
