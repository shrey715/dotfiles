import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.services

// A large pointer in place of the real one while you shake it, so you can find it. hypr/shake.lua notices that.
PanelWindow {
    id: root
    property bool shaken: false
    property var arrow: null       // { picture, x, y }, with its tip

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "found"
    color: "transparent"
    visible: (shaken || image.grow > image.real + 0.01) && arrow !== null

    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void { if (event.name === "custom" && event.data.startsWith("pointer ")) root.shaken = event.data === "pointer shaken"; }
    }
    Process {
        running: true
        command: [Prefs.ask, "cursor", Prefs.now.cursor]
        onCommandChanged: running = true
        stdout: StdioCollector { onStreamFinished: { try { root.arrow = JSON.parse(text); } catch (e) { root.arrow = null; } } }
    }

    HoverHandler { id: at; cursorShape: Qt.BlankCursor }
    // Whoever clicks has found it.
    TapHandler { acceptedButtons: Qt.AllButtons; onPressedChanged: if (pressed) root.shaken = false }
    Image {
        id: image
        visible: at.hovered
        source: root.arrow?.picture ?? ""
        x: at.point.position.x - (root.arrow?.x ?? 0)
        y: at.point.position.y - (root.arrow?.y ?? 0)
        transform: Scale { origin.x: root.arrow?.x ?? 0; origin.y: root.arrow?.y ?? 0; xScale: image.grow; yScale: image.grow }
        readonly property real real: Prefs.now.cursorSize / 96
        property real grow: root.shaken ? 1 : real
        Behavior on grow { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }
}
