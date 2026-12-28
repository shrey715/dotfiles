import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The wallpaper over everything, to take a color from it.
PanelWindow {
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "backdrop"
    Image {
        id: picture
        anchors.fill: parent
        source: Prefs.wallpaper ? "file://" + Prefs.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }
}
