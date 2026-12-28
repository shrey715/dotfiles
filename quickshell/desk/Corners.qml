pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// Push the pointer into a corner of the screen to open something.
Scope {
    id: root
    required property var screen
    readonly property var acts: ({
        overview: () => Ui.survey("", screen.name), windows: () => Ui.survey("windows", screen.name), launcher: () => Ui.toggle("launcher", screen.name), hub: () => Ui.toggle("hub", screen.name),
        control: () => Ui.toggle("control", screen.name), clips: () => Ui.toggle("clips", screen.name),
        desktop: () => Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.focus({ workspace = "emptym" })']),
        lock: () => Quickshell.execDetached(["systemctl", "--user", "start", "lockscreen.service"])
    })
    Variants {
        model: ["topLeft", "topRight", "bottomLeft", "bottomRight"].filter(c => root.acts[Prefs.now.corners[c]])
        PanelWindow {
            id: corner
            required property string modelData
            readonly property bool up: modelData.startsWith("top")
            readonly property bool first: modelData.endsWith("Left")
            screen: root.screen
            anchors { top: up; bottom: !up; left: first; right: !first }
            implicitWidth: 3
            implicitHeight: 3
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "corner"
            // It has to stay there for a moment, and leave before it counts again.
            HoverHandler { id: hover; onHoveredChanged: if (hovered) wait.start(); else wait.stop() }
            Timer { id: wait; interval: 140; onTriggered: if (!Ui.held) root.acts[Prefs.now.corners[corner.modelData]]?.() }
        }
    }
}
