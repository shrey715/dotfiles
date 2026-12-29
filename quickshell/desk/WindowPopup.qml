import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.parts
import qs.notches
import qs.services

// The menu of a window, at the window. The one behind its name in the bar is the same.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Tasks.menu?.screen === monitor
    readonly property var at: Hyprland.monitorFor(screen)
    property real spotX: 0
    property real spotY: 0
    property bool barred: false
    onOnChanged: if (on) { barred = Tasks.menu.barred; spotX = Tasks.menu.x - (at?.x ?? 0); spotY = Tasks.menu.y - (at?.y ?? 0); }

    visible: on || card.opacity > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "window-menu"
    WlrLayershell.keyboardFocus: on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: root.on; onActivated: Tasks.menu = null }
    MouseArea { anchors.fill: parent; enabled: root.on; acceptedButtons: Qt.AllButtons; onPressed: Tasks.menu = null }

    Rectangle {
        id: card
        x: Math.max(8, Math.min(parent.width - width - 8, root.spotX))
        y: Math.max(44, Math.min(parent.height - height - 8, root.spotY))
        width: 292
        height: (menu.item?.height ?? 0) + 20
        radius: Theme.r(24)
        color: Theme.ground
        border { width: 1; color: Theme.raised }
        opacity: root.on ? 1 : 0
        property real size: root.on ? 1 : 0.88
        transform: Scale { origin.x: root.spotX - card.x; origin.y: root.spotY - card.y; xScale: card.size; yScale: card.size }
        Fade on opacity {}
        Glide on size { shrink: 0.14 }
        MouseArea { anchors.fill: parent }
        Loader { id: menu; x: 10; y: 10; active: root.visible; sourceComponent: WindowMenu { barred: root.barred; onDone: Tasks.menu = null } }
    }
}
