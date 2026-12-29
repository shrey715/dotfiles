import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// What uses the camera, the microphone, the screen or your location, in the corner while the bar can't show it.
PanelWindow {
    anchors { top: true; right: true }
    implicitWidth: 24
    implicitHeight: 80
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "beacon"
    Column {
        anchors { right: parent.right; rightMargin: 8 }
        y: 8
        spacing: 4
        Repeater { model: ScriptModel { values: Uses.list; objectProp: "kind" } Rectangle { required property var modelData; width: 10; height: 10; radius: 5; color: modelData.color; border { width: 1.5; color: "#a0000000" } } }
    }
}
