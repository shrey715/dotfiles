pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// After a window went into its place, the others are offered for the room next to it (hypr/windows.lua). It takes no
// keys, and goes away when you do anything else.
PanelWindow {
    id: root
    required property string monitor
    readonly property var at: Hyprland.monitors.values.find(m => m.name === monitor) ?? null
    property bool on: false
    property var room: [0, 0, 0, 0]
    property var windows: []
    function done(): void { on = false; }

    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (["workspacev2", "closewindow", "openwindow", "movewindowv2"].includes(event.name)) return root.done();
            if (event.name === "activewindowv2" && root.on && !fresh.running) return root.done();
            if (event.name !== "custom" || !event.data.startsWith("assist ")) return;
            const [x, y, w, h, names] = event.data.slice(7).split(" ");
            const m = root.at;
            if (!names || !m || Number(x) < m.x - 1 || Number(x) >= m.x + m.width / m.scale) return root.done();
            const all = names.split(",").map(a => Hyprland.toplevels.values.find(t => t.address.replace(/^0x/, "") === a.replace(/^0x/, ""))).filter(Boolean);
            if (!all.length) return root.done();
            root.room = [Number(x) - m.x, Number(y) - m.y, Number(w), Number(h)];
            root.windows = all;
            root.on = true;
            fresh.restart();
            enough.restart();
        }
    }
    Timer { id: fresh; interval: 500 }       // the window that was put there is still getting its focus
    Timer { id: enough; interval: 9000; onTriggered: if (over.hovered) restart(); else root.done() }

    visible: on || card.opacity > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region { item: root.on ? card : null }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "assist"

    Rectangle {
        id: card
        x: root.room[0]
        y: root.room[1]
        width: root.room[2]
        height: root.room[3]
        radius: Theme.r(14)
        color: Qt.alpha(Theme.ground, 0.9)
        border { width: 1; color: Theme.raised }
        opacity: root.on ? 1 : 0
        scale: root.on ? 1 : 0.97
        Behavior on opacity { SequentialAnimation { PauseAnimation { duration: root.on ? 160 : 0 } NumberAnimation { duration: 160 } } }
        Behavior on scale { SequentialAnimation { PauseAnimation { duration: root.on ? 160 : 0 } NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } }
        HoverHandler { id: over }
        TapHandler { onTapped: root.done() }

        Grid {
            id: grid
            readonly property int count: Math.min(root.windows.length, 6)
            readonly property bool tall: card.height > card.width
            columns: Math.max(1, Math.min(count, tall ? count > 3 ? 2 : 1 : Math.min(3, Math.ceil(Math.sqrt(count)))))
            readonly property int down: Math.ceil(count / columns)
            readonly property real wide: Math.min(300, (card.width - 48 - (columns - 1) * 18) / columns, ((card.height - 48) / down - 56) * 1.6)
            anchors.centerIn: parent
            spacing: 18
            Repeater {
                model: root.windows.slice(0, 6)
                Item {
                    id: one
                    required property HyprlandToplevel modelData
                    readonly property var size: modelData.lastIpcObject?.size ?? [16, 10]
                    width: grid.wide
                    height: grid.wide / 1.6 + 38
                    Rectangle { anchors { fill: shot; margins: -4 } radius: Theme.r(16); color: "transparent"; border { width: 2; color: hover.hovered ? Theme.ink : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } } }
                    ClippingRectangle {
                        id: shot
                        width: parent.width
                        height: parent.width / 1.6
                        radius: Theme.r(12)
                        color: Theme.raised
                        ScreencopyView {
                            id: view
                            readonly property real k: Math.max(shot.width / one.size[0], shot.height / one.size[1])
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: one.size[0] * k
                            height: one.size[1] * k
                            captureSource: root.visible ? one.modelData.wayland : null
                        }
                        IconImage { anchors.centerIn: parent; visible: !view.hasContent; implicitSize: 40; source: Apps.icon(one.modelData.lastIpcObject?.class ?? "") }
                    }
                    Row {
                        anchors { top: shot.bottom; topMargin: 12; horizontalCenter: parent.horizontalCenter }
                        spacing: 8
                        IconImage { implicitSize: 20; source: Apps.icon(one.modelData.lastIpcObject?.class ?? "") }
                        Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, one.width - 28); text: one.modelData.title; size: 13; color: hover.hovered ? Theme.ink : Theme.soft }
                    }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { root.done(); Tasks.lua(`require("windows").fill("0x${one.modelData.address.replace(/^0x/, "")}")`); } }
                }
            }
        }
    }
}
