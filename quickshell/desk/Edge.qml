import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs

// Where a window you drag to an edge would go, and the strip of ways to divide the screen. hypr/edges.lua says so: while
// you drag, the pointer belongs to Hyprland, so it also knows which part you are over.
PanelWindow {
    id: root
    required property string monitor
    property var spot: null          // [x, y, width, height] on all screens together
    readonly property var at: Hyprland.monitors.values.find(m => m.name === monitor) ?? null
    readonly property bool on: spot !== null && at !== null && spot[0] >= at.x - 1 && spot[0] < at.x + at.width / at.scale && spot[1] >= at.y - 1 && spot[1] < at.y + at.height / at.scale
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "custom") return;
            const [what, ...rest] = event.data.split(" ");
            if (what === "edge") root.spot = rest[0] === "none" ? null : rest.map(Number);
            else if (what === "pick") root.picked = Number(rest[0]) - 1;
            else if (what === "strip") {
                const all = rest[0] === "none" ? [] : rest.map(c => c.split(",").map(Number));
                root.parting = all.length > 0 && root.at !== null && all[0][0] >= root.at.x && all[0][0] < root.at.x + root.at.width / root.at.scale;
                if (root.parting) { root.strip = all[0]; root.cells = all.slice(1); }
            }
        }
    }
    property bool parting: false     // the strip is there
    property var strip: [0, 0, 0, 0]
    property var cells: []
    property int picked: -1
    onSpotChanged: place()
    onOnChanged: place()
    function place(): void { if (!spot || !on) return; ghost.x = spot[0] - at.x; ghost.y = spot[1] - at.y; ghost.width = spot[2]; ghost.height = spot[3]; }

    visible: on || ghost.opacity > 0 || parting || ways.opacity > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "edge"
    Rectangle {
        id: ghost
        radius: Theme.r(14)
        color: Qt.alpha(Theme.ink, 0.13)
        border { width: 2; color: Theme.second }
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 130 } }
        Behavior on x { enabled: ghost.opacity > 0; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: ghost.opacity > 0; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on width { enabled: ghost.opacity > 0; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: ghost.opacity > 0; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        id: ways
        x: root.strip[0] - (root.at?.x ?? 0)
        y: root.strip[1] - (root.at?.y ?? 0) - (root.parting ? 0 : 14)
        width: root.strip[2]
        height: root.strip[3]
        radius: Theme.r(24)
        color: Theme.ground
        border { width: 1; color: Theme.raised }
        opacity: root.parting ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Repeater {
            model: root.cells
            Rectangle {
                required property var modelData
                required property int index
                readonly property bool on: root.picked === index
                x: modelData[0] - root.strip[0] + 2
                y: modelData[1] - root.strip[1] + 2
                width: modelData[2] - 4
                height: modelData[3] - 4
                radius: 8
                color: on ? Theme.accent : Theme.raised
                Behavior on color { ColorAnimation { duration: Theme.fast } }
            }
        }
    }
}
