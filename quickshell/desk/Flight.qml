pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.parts
import qs.services

// A window on its way into its icon in the dock, or out of it (services/Flights.qml). Only there while one flies.
PanelWindow {
    id: root
    required property string monitor
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "flight"

    Repeater {
        model: ScriptModel { values: Flights.list.filter(f => f.screen === root.monitor); objectProp: "address" }
        ClippingRectangle {
            id: one
            required property var modelData
            readonly property var icon: Flights.docks[root.monitor]?.(modelData.window.wayland) ?? Qt.rect(root.width / 2 - 20, root.height, 40, 40)
            property bool off: false
            // At 0 it is the window, at 1 the icon
            property real part: off ? modelData.out ? 1 : 0 : modelData.out ? 0 : 1
            Glide on part { time: 0.3 }
            readonly property real small: Math.min(icon.width / modelData.w, icon.height / modelData.h)
            readonly property real size: 1 + (small - 1) * part
            width: modelData.w
            height: modelData.h
            x: modelData.x + (icon.x + icon.width / 2 - modelData.x - width / 2) * part
            y: modelData.y + (icon.y + icon.height / 2 - modelData.y - height / 2) * part
            scale: size
            radius: Prefs.now.corner / Math.max(0.3, size)
            color: "transparent"
            opacity: view.hasContent ? Math.min(1, (1 - part) * 4) : 0
            onPartChanged: if (off && part === (modelData.out ? 1 : 0)) { if (!modelData.out) Flights.lua("landed", modelData); end.start(); }
            ScreencopyView { id: view; anchors.fill: parent; captureSource: one.modelData.window.wayland; paintCursor: false; onHasContentChanged: if (hasContent && !one.off) { if (one.modelData.out) Flights.lua("away", one.modelData); go.start(); } }
            // A picture later, so that it lies over the window before that goes
            Timer { id: go; interval: 16; onTriggered: one.off = true }
            Timer { id: end; interval: one.modelData.out ? 0 : 90; onTriggered: Flights.done(one.modelData) }
        }
    }
}
