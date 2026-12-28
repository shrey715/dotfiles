import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// The launcher, in the middle of the screen you are on.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Ui.open === "launcher" && Ui.screen === monitor
    property bool alive: false             // while it can be seen
    onOnChanged: if (on) alive = true

    visible: alive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "launcher"
    WlrLayershell.keyboardFocus: on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Item {
        anchors.fill: parent
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic; onRunningChanged: if (!running && !root.on) root.alive = false } }
        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.55 }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Ui.close() }
        Rectangle {
            // The top stays where it is, and the list grows down from it.
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round((parent.height - find.most) / 2)
            width: find.item?.width ?? 600
            clip: true
            height: find.item?.height ?? 0
            radius: Theme.r(30)
            color: Theme.ground
            border { width: 1; color: Theme.raised }
            scale: root.on ? 1 : 0.97
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent }
            Loader {
                id: find
                readonly property int most: 646
                active: root.alive
                sourceComponent: Launcher { enabled: root.on; onClosed: Ui.close() }
            }
        }
    }
}
