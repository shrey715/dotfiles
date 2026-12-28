import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The wallpaper over everything, to take a color from it.
PanelWindow {
    visible: Dropper.backdrop || picture.opacity > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "backdrop"
    Image {
        id: picture
        anchors.fill: parent
        source: parent.visible && Prefs.wallpaper ? "file://" + Prefs.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        opacity: Dropper.backdrop ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }
}
